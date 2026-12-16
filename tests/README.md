# Tests

The [Tests workflow](../.github/workflows/tests.yml) runs the Power Query SDK test suites that Microsoft uses to certify connectors with PQTest on a Windows runner.
See [PQSDKTestSuites.md](https://github.com/microsoft/DataConnectors/blob/master/testframework/tests/PQSDKTestSuites.md) for the test framework.

`ConnectorConfigs/ClickHouse` holds the parameter query and the settings of each suite, in the layout of the test framework.
To skip a test that fails for a known reason, add it to `TestFilters` in the suite's settings file, as described in PQSDKTestSuites.md.
