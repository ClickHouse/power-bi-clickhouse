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
    [string]$Password = ''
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

$credential = & $PQTest credential-template -e $Extension -q $parameterQuery -ak UsernamePassword | ConvertFrom-Json
$credential.AuthenticationProperties.Username = 'default'
$credential.AuthenticationProperties.Password = $Password
# The output is discarded: it could contain the password in a form that GitHub does not mask.
$credential | ConvertTo-Json -Compress | & $PQTest set-credential -e $Extension -q $parameterQuery | Out-Null
if ($LASTEXITCODE -ne 0) { throw "set-credential failed with exit code $LASTEXITCODE" }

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
