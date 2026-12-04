// Use this file to write queries to test your data connector
let
    result = ClickHouse.Database("localhost", 8123, "default")
in
    result