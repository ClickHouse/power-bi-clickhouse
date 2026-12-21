# Tests

The [Tests workflow](../.github/workflows/tests.yml) runs the Power Query SDK test suites that Microsoft uses to certify connectors with PQTest on a Windows runner.
See [PQSDKTestSuites.md](https://github.com/microsoft/DataConnectors/blob/master/testframework/tests/PQSDKTestSuites.md) for the test framework.

`ConnectorConfigs/ClickHouse` holds the parameter query and the settings of each suite, in the layout of the test framework.
The ClickHouse Cloud job runs the suites twice: as `default` with a password, and as a test user who signs in with ClickHouse Cloud.
For the sign-in, `run-tests.ps1 -OAuth` calls the connector's StartLogin and FinishLogin, which the build of this job exports as `ClickHouse.TestOAuth`, and `cloud-oauth-sign-in.mjs` enters the user's email and password in headless Chrome in between.
It then runs the connector's Refresh handler once before the suites.
The test user needs an email and password (no SAML, no MFA), access to the test service, and read access to the database that each run creates (`pqtest_<epoch milliseconds>`), so a grant that also covers databases created later. The secrets are `CONNECTORS_TEAM_TESTS_CLOUD_OAUTH_USER` and `CONNECTORS_TEAM_TESTS_CLOUD_OAUTH_PASSWORD`.

To skip a test that fails for a known reason, add it to `TestFilters` in the suite's settings file, as described in PQSDKTestSuites.md.
