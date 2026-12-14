// The tables of the test framework, loaded by tests/load-test-data.sh.
let
    Database = ClickHouse.Database("localhost", 8123, "pqtest"){[Name = "pqtest"]}[Data],
    Table = (name) => Database{[Name = name]}[Data]
in
    [
        taxi_table = Table("NycTaxiData"),
        taxi_date_table = Table("NycTaxiDateData"),
        zone_table = Table("TaxiZoneLookup"),
        misc_table = Table("misc_table")
    ]
