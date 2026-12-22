# ClickHouse PowerBI Connector changelog

## Unreleased

### New features

- Sign in with a ClickHouse Cloud account (OAuth 2.0 with PKCE), in Power BI Desktop and the Power BI Service.
  Requires ClickHouse ODBC driver 1.8.0 or later. <!-- TODO: placeholder until ClickHouse/clickhouse-odbc#756 is released -->
  Accounts with SAML SSO are supported, with a limitation described in the [README](README.md#sign-in-with-a-clickhouse-cloud-account).

### Bug fixes

- Validate the host: surrounding spaces and trailing slashes are removed, and a host with `@`, `/`, `?`, `#` or `\`
  is rejected with a clear error. Such hosts failed in the driver, or with `@` sent the credentials to the host after it.

## 0.1.4-beta, 2024-01-14

### Bug fixes

- Fix casting issue [#9](https://github.com/ClickHouse/power-bi-clickhouse/issues/9) by overwrite SQL_CONVERT_FUNCTIONS
  to let Power BI know that ClickHouse uses CAST and not CONVERT.

## 0.1.3-beta, 2024-01-02

### Bug fixes

- Fix ODBC options parsing. [#11](https://github.com/ClickHouse/power-bi-clickhouse/issues/11)
- Rename output mez file

## 0.1.2-beta, 2023-12-07

### Bug fixes

- Fix test connection handler gateway
  usage. [#5](https://github.com/ClickHouse/power-bi-clickhouse/issues/5) + [#3](https://github.com/ClickHouse/power-bi-clickhouse/issues/3)
- Rename connector

## 0.1.1-beta, 2023-09-20

### Bug fixes

- Fix data types mapping issue. [#1](https://github.com/ClickHouse/power-bi-clickhouse/issues/1)

## 0.1.0-beta, 2023-09-12

### Bug fixes

- Fixed a core issue in the build process to make it compatible with non-SSL
  instances. [#2](https://github.com/ClickHouse/power-bi-clickhouse/issues/2)

## 0.0.1-beta, 2023-08-22

### Improvements

- The initial version of the Power BI <> ClickHouse connector. Support direct query mode
