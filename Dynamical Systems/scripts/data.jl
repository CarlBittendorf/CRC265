include("../startup.jl")

using CSV

df = d"CRC265 Dynamical Systems"

CSV.write(joinpath("data", "CRC265 Dynamical Systems.csv"), df)