# ClickHouse PowerBI Connector changelog

## Unreleased

### Breaking changes

- The data source path now includes the tenant field, so existing connections ask for their
  credentials again. On-premises data gateway data sources may need to be re-created or re-mapped to their datasets.

### New features

- Microsoft Entra ID authentication. A new optional field, **Microsoft Entra ID Tenant**, takes the organization's
  Microsoft Entra domain (or tenant ID). The token is requested for `api://<host>`, which the organization sets as the
  Application ID URI of the app registration from the ClickHouse guide, so users don't need its client ID. The sign-in
  uses the tenant's own endpoint, so single-tenant app registrations work, and the Entra ID access token is passed to
  the ODBC driver as `AccessToken`. Requires ClickHouse ODBC driver 1.6.0 or later. See the
  README for the setup.
- Rejected credentials (SQLSTATE `28000`) now prompt the user to sign in again.
- The server field is labelled "Host".

### Security

- A host containing `@`, `/`, `?`, `#` or `\` is rejected. The driver writes the host into the request URL as is, so
  such a value sent the credentials to a different host than the one shown in the credential prompt.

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
