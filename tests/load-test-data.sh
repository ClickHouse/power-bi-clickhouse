#!/usr/bin/env bash
# Creates a database with the tables of the Power Query SDK test framework and loads its CSV files.
# Usage: load-test-data.sh <DataConnectors/testframework/data> [ClickHouse HTTP(S) URL] [database]
# The user is `default`, with the password in CLICKHOUSE_PASSWORD (default: none).
set -euo pipefail

data_dir=$1
url=${2:-http://localhost:8123}
db=${3:-pqtest}

query() { # $1 = query, stdin = request body (optional)
  curl -sS --fail-with-body -u "default:${CLICKHOUSE_PASSWORD:-}" --url-query "query=$1" --data-binary @- "$url/"
}

query "DROP DATABASE IF EXISTS $db" < /dev/null
query "CREATE DATABASE $db" < /dev/null

# Column types follow the Sanity/*Schema.query.pqout files: only the date table has non-nullable columns.
query "CREATE TABLE $db.NycTaxiData (
  RecordID Nullable(Int32),
  VendorID Nullable(Int32),
  lpep_pickup_datetime Nullable(DateTime),
  lpep_dropoff_datetime Nullable(DateTime),
  store_and_fwd_flag Nullable(Bool),
  RatecodeID Nullable(Int32),
  PULocationID Nullable(Int32),
  DOLocationID Nullable(Int32),
  passenger_count Nullable(Int32),
  trip_distance Nullable(Float64),
  fare_amount Nullable(Float64),
  extra Nullable(Float64),
  mta_tax Nullable(Float64),
  tip_amount Nullable(Float64),
  tolls_amount Nullable(Float64),
  ehail_fee Nullable(Float64),
  improvement_surcharge Nullable(Float64),
  total_amount Nullable(Float64),
  payment_type Nullable(Int32),
  trip_type Nullable(Int32),
  congestion_surcharge Nullable(Float64)
) ENGINE = MergeTree ORDER BY tuple()" < /dev/null

query "CREATE TABLE $db.NycTaxiDateData (
  RecordID Int32,
  lpep_pickup_date Date,
  lpep_dropoff_date Nullable(Date)
) ENGINE = MergeTree ORDER BY RecordID" < /dev/null

query "CREATE TABLE $db.TaxiZoneLookup (
  LocationID Nullable(Int32),
  Borough Nullable(String),
  Zone Nullable(String),
  service_zone Nullable(String)
) ENGINE = MergeTree ORDER BY tuple()" < /dev/null

query "CREATE TABLE $db.misc_table (
  DATETIMEFIELD Nullable(DateTime64(3)),
  BOOLEANFIELD Nullable(Bool),
  BIGNUMERICFIELD Nullable(Decimal(38, 18)),
  NUMERICFIELD Nullable(Decimal(12, 6)),
  INTEGERFIELD Nullable(Int32),
  STRINGFIELD Nullable(String)
) ENGINE = MergeTree ORDER BY tuple()" < /dev/null

# Some integer columns of the taxi CSV are written as floats ("1.0"): read them as Float64, insert casts them.
query "INSERT INTO $db.NycTaxiData SELECT * FROM input('
  RecordID Int32, VendorID Int32, lpep_pickup_datetime DateTime, lpep_dropoff_datetime DateTime,
  store_and_fwd_flag Nullable(Bool), RatecodeID Nullable(Float64), PULocationID Int32, DOLocationID Int32,
  passenger_count Nullable(Float64), trip_distance Float64, fare_amount Float64, extra Float64, mta_tax Float64,
  tip_amount Float64, tolls_amount Float64, ehail_fee Nullable(Float64), improvement_surcharge Float64,
  total_amount Float64, payment_type Nullable(Float64), trip_type Nullable(Float64), congestion_surcharge Nullable(Float64)
') FORMAT CSVWithNames" < "$data_dir/nyc_taxi_tripdata.csv"
query "INSERT INTO $db.NycTaxiDateData FORMAT CSVWithNames" < "$data_dir/nyc_taxi_trip_date_data.csv"
query "INSERT INTO $db.TaxiZoneLookup FORMAT CSVWithNames" < "$data_dir/taxi+_zone_lookup.csv"
query "INSERT INTO $db.misc_table FORMAT CSVWithNames" < "$data_dir/misc_table.csv"

query "SELECT table, total_rows FROM system.tables WHERE database = '$db' ORDER BY table FORMAT PrettyCompact" < /dev/null
