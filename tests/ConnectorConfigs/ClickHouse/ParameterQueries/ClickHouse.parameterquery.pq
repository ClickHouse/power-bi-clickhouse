// The tables of the test framework, loaded by tests/load-test-data.sh.
// tests/run-tests.ps1 replaces Server, Port and Database.
let
    Server = "localhost",
    Port = 8123,
    Database = "pqtest",
    Tables = ClickHouse.Database(Server, Port, Database){[Name = Database]}[Data],
    Table = (name) => Tables{[Name = name]}[Data]
in
    [
        taxi_table = Table("NycTaxiData"),
        taxi_date_table = Table("NycTaxiDateData"),
        zone_table = Table("TaxiZoneLookup"),
        misc_table = Table("misc_table")
    ]
