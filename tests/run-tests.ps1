# Runs the Power Query SDK test suites (DataConnectors/testframework) against the connector with PQTest.exe.
# Exits with 1 when a test fails or PQTest gives no result.
param(
    [Parameter(Mandatory)] [string]$PQTest,
    [Parameter(Mandatory)] [string]$Extension,
    # DataConnectors/testframework/tests, into which ConnectorConfigs is copied
    [Parameter(Mandatory)] [string]$TestFramework,
    [Parameter(Mandatory)] [string]$ResultsDir,
    [string]$Server = 'localhost',
    [int]$Port = 8123,
    [string]$Database = 'pqtest',
    [string]$Password = '',
    # Sign in with ClickHouse Cloud (CLICKHOUSE_OAUTH_USER/PASSWORD); needs a .mez with ClickHouse.TestOAuth and playwright-core.
    [switch]$OAuth
)
$ErrorActionPreference = 'Stop'

$PQTest = (Resolve-Path $PQTest).Path
$Extension = (Resolve-Path $Extension).Path
New-Item -ItemType Directory -Force -Path $ResultsDir | Out-Null
$ResultsDir = (Resolve-Path $ResultsDir).Path

# The paths in the settings files are relative to the working directory, as in RunPQSDKTestSuites.ps1.
Copy-Item -Recurse -Force (Join-Path $PSScriptRoot 'ConnectorConfigs') $TestFramework
Set-Location $TestFramework
$config = 'ConnectorConfigs\ClickHouse'
$parameterQuery = "$config\ParameterQueries\ClickHouse.parameterquery.pq"

$query = Get-Content $parameterQuery -Raw
foreach ($replacement in @(
    @('Server = "localhost"', "Server = ""$Server"""),
    @('Port = 8123', "Port = $Port"),
    @('Database = "pqtest"', "Database = ""$Database""")
)) {
    if (-not $query.Contains($replacement[0])) { throw "$parameterQuery has no '$($replacement[0])'" }
    $query = $query.Replace($replacement[0], $replacement[1])
}
Set-Content -Path $parameterQuery -Value $query -NoNewline

if ($OAuth) {
    # Returns the record of an M expression as a hashtable; the output is not printed, since it can contain tokens.
    function Invoke-ConnectorQuery([string]$expression) {
        $file = Join-Path ([IO.Path]::GetTempPath()) "$([guid]::NewGuid().ToString('N')).query.pq"
        Set-Content -Path $file -Value $expression
        try { $result = @((& $PQTest run-test -e $Extension -q $file) -join "`n" | ConvertFrom-Json)[0] }
        finally { Remove-Item $file }
        if ($result.Status -ne 'Passed') { throw "PQTest run-test failed: $($result.Details)" }
        $record = @{}
        foreach ($field in $result.Output) { $record[$field.Name] = $field.Value }
        $record
    }
    function ConvertTo-MText([string]$text) { '"' + $text.Replace('#(', '#(#)(').Replace('"', '""') + '"' }

    # StartLogin and FinishLogin of the connector, with the browser sign-in in between.
    $dataSourcePath = ConvertTo-MText ([ordered]@{ server = $Server; port = $Port } | ConvertTo-Json -Compress)
    $state = [guid]::NewGuid().ToString('N')
    $login = Invoke-ConnectorQuery @"
let login = ClickHouse.TestOAuth[StartLogin](null, $dataSourcePath, "$state", null)
in [LoginUri = login[LoginUri], Context = login[Context], TokenUrl = ClickHouse.TestOAuth[Environment]($dataSourcePath)[TokenUrl]]
"@
    # Outside of a sign-in, the token request needs a credential for its URL.
    & $PQTest credential-template -e $Extension -dsk Web -dsp $login.TokenUrl -ak Anonymous |
        & $PQTest set-credential -e $Extension -dsk Web -dsp $login.TokenUrl | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "set-credential for $($login.TokenUrl) failed with exit code $LASTEXITCODE" }

    $env:LOGIN_URI = $login.LoginUri
    $callbackUri = node (Join-Path $PSScriptRoot 'cloud-oauth-sign-in.mjs')
    if ($LASTEXITCODE -ne 0) { throw "The ClickHouse Cloud sign-in failed with exit code $LASTEXITCODE" }
    $token = Invoke-ConnectorQuery @"
ClickHouse.TestOAuth[FinishLogin](null, $dataSourcePath, $(ConvertTo-MText $login.Context), $(ConvertTo-MText $callbackUri), "$state")
"@
    Write-Output "::add-mask::$($token.access_token)"
    Write-Output "::add-mask::$($token.refresh_token)"

    $credential = & $PQTest credential-template -e $Extension -q $parameterQuery -ak OAuth2 | ConvertFrom-Json
    $credential.AuthenticationProperties.AccessToken = $token.access_token
    $credential.AuthenticationProperties.RefreshToken = $token.refresh_token
    $credential.AuthenticationProperties.Expires = [DateTimeOffset]::UtcNow.AddSeconds($token.expires_in).ToString('r')
} else {
    $credential = & $PQTest credential-template -e $Extension -q $parameterQuery -ak UsernamePassword | ConvertFrom-Json
    $credential.AuthenticationProperties.Username = 'default'
    $credential.AuthenticationProperties.Password = $Password
}
# The output is discarded: it could contain the password in a form that GitHub does not mask.
$credential | ConvertTo-Json -Compress | & $PQTest set-credential -e $Extension -q $parameterQuery | Out-Null
if ($LASTEXITCODE -ne 0) { throw "set-credential failed with exit code $LASTEXITCODE" }

if ($OAuth) {
    # Runs the connector's Refresh handler. PQTest hides the tokens in its output.
    $refresh = (& $PQTest refresh-credential -e $Extension -q $parameterQuery) -join "`n"
    $status = try { ($refresh | ConvertFrom-Json).Status } catch { $null }
    if ($status -ne 'Success') {
        Write-Output $refresh
        throw 'refresh-credential failed'
    }
}

$passed = 0
$failed = 0
foreach ($settings in Get-ChildItem "$config\Settings\*.json") {
    Write-Output "::group::$($settings.BaseName)"
    $raw = (& $PQTest compare -p -e $Extension -sf $settings.FullName) -join "`n"
    $exitCode = $LASTEXITCODE
    Set-Content -Path (Join-Path $ResultsDir "$($settings.BaseName).json") -Value $raw
    try { $results = @($raw | ConvertFrom-Json) } catch { $results = @() }
    if ($results.Count -eq 0) {
        $failed++
        Write-Output "::error::$($settings.BaseName): no test results from PQTest (exit code $exitCode)"
        Write-Output $raw
    }
    foreach ($test in $results) {
        $name = Split-Path $test.Name -Leaf
        if ($test.Status -eq 'Passed') {
            $passed++
            Write-Output "passed: $name"
            continue
        }
        $failed++
        Write-Output "::error::$($settings.BaseName): $name $($test.Status)"
        Write-Output ($test | ConvertTo-Json -Depth 10)
    }
    Write-Output '::endgroup::'
}

Write-Output "Passed: $passed, failed: $failed"
if ($failed -gt 0) { exit 1 }
