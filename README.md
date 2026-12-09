<p align="center" style="font-size:300%">
<img src=".static/clickhouse.png" width="200px" align="center">
<img src=".static/powerbi.svg" width="200px" align="center">
<h1 align="center">ClickHouse Connector for Power BI</h1>
</p>
<br/>

## Introduction

This MS certified connector allows you to retrieve data from ClickHouse directly into Power BI for analysis and visualization.

## Features

- **Direct Query**: The connector supports Direct Query mode, allowing you to work with large datasets in real-time.
- **ODBC Driver Configuration**: Customize the ODBC driver settings to meet your specific requirements.
- **Microsoft Certification**: This connector was certified by the Connectors team at Microsoft. It is available by default in all latest PowerBI distributions.

## Installation

The connector is available in Microsoft recent distributions. If you can't update to one of those, please refer the next section: [Manual Installation](#manual-installation).


1. Download and install the [ClickHouse ODBC driver](https://github.com/ClickHouse/clickhouse-odbc).
1. Click on "Get Data" and search for "ClickHouse".
1. Enter the required connection details, such as host name (without `https://`, port or path), port, database name, and optional connection options.
1. Enter your username and password.
1. Choose the desired data retrieval mode: Import or Direct Query.
1. Click "OK" to establish the connection and start working with ClickHouse data in Power BI.


## Manual Installation

1. Download and install the [ClickHouse ODBC driver](https://github.com/ClickHouse/clickhouse-odbc).
1. Create the following directory for the custom connector "Documents\Power BI Desktop\Custom Connectors" directory.
1. Download the latest release of the Power BI Connector for ClickHouse from the [Releases](https://github.com/ClickHouse/power-bi-clickhouse/releases) section and place it in the directory you just created.
1. Enable unsigned connectors loading in File &rarr; Options and settings &rarr; Options &rarr; Security &rarr; Data Extensions &rarr; Allow any extension to load without warning or validation.
1. Continue to step 2 in the previous section.


## Microsoft Entra ID authentication

Users can sign in with Microsoft Entra ID instead of a username and password.
The connector passes the Entra ID access token to the ODBC driver, which sends it to ClickHouse as a bearer token.

Requirements:

- ClickHouse Cloud on the Enterprise plan, with JWT authentication with Microsoft Entra ID set up as described in [the ClickHouse guide](https://clickhouse.com/docs/products/cloud/guides/security/cloud-access-management/jwt-authentication-entra-id).
- ClickHouse ODBC driver 1.6.0 or later.

The app registration stays single-tenant, as in the ClickHouse guide.
It must issue v2 access tokens (`api.requestedAccessTokenVersion`, or `accessTokenAcceptedVersion` in the legacy manifest, set to `2`), so that their audience and issuer match the ClickHouse configuration.
Two additional settings are needed for Power BI:

1. After saving the v2 token setting, add `api://<host>` to `identifierUris` in the app's **Manifest**, next to the existing `api://<client-id>`, where `<host>` is the ClickHouse host name users enter in Power BI, in lowercase and without `https://`, port or trailing slash.
   **Expose an API** shows only one Application ID URI, so additional ones can only be added in the manifest.
   Add one entry per ClickHouse host, for example:
   ```json
   "identifierUris": [
       "api://<client-id>",
       "api://abc123.eu-west-1.aws.clickhouse.cloud"
   ]
   ```
   The connector requests the token for `api://<host>`, so users don't need the app's client ID.
1. Under **Expose an API** > **Authorized client applications**, add the Power Query client applications `a672d62c-fc7b-4e81-a576-e60dc46e951d` (Power BI Desktop) and `b52893c8-bc2e-47fc-918b-77022b299bbc` (Power BI Service) for the `access_as_application` scope from the ClickHouse guide.
   See [Configuring Microsoft Entra for a custom connector](https://learn.microsoft.com/en-us/power-query/configure-microsoft-entra-for-connector).

To connect, select **ClickHouse** in **Get Data** and enter, in addition to **Host** and **Port**:

- **Microsoft Entra ID Tenant**: your organization's Microsoft Entra domain, for example `contoso.onmicrosoft.com`. Every tenant has one; admins find it under **Domain names** in the Microsoft Entra admin center. The Directory (tenant) ID also works.

Then sign in with **Microsoft Entra ID** when asked for credentials.
The field is only used by Microsoft Entra ID sign-in; leave it empty to sign in with a username and password.

The access token is sent to the host shown in the credential prompt, so only sign in for hosts you trust.
We recommend connecting over HTTPS (port 443 or 8443, or the `SSLMode` option), because a token sent over plain HTTP can be intercepted and reused until it expires.

## Power BI Service

For cloud usage, please refer to [Microsoft documentation](https://learn.microsoft.com/en-us/power-bi/connect-data/service-gateway-custom-connectors#enable-and-use-custom-connectors) for information on enabling custom data connectors in the cloud using on-premises data gateway.

## Documentation

For more information about the ClickHouseODBCConnector functions, configuration options, and usage examples, refer to the [official documentation](https://clickhouse.com/docs/en/integrations/powerbi).

## Support and Feedback

If you encounter any issues or have feedback regarding the Power BI Connector for ClickHouse, please [submit an issue on GitHub](https://github.com/ClickHouse/power-bi-clickhouse/issues).
