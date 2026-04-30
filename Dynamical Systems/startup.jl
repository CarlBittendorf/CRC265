using DataToolkit, Chain, DataFrames, CSV, AmbulatoryAssessmentAnalysis, ShiftedArrays,
      LocalPoly, MixedModels, StatsModels, Effects, HiddenMarkovModels, LogExpFunctions,
      Distributions, PrettyTables, AlgebraOfGraphics, CairoMakie, GeometryBasics, Colors
using MultipleTesting: adjust, PValues, Holm
using Statistics, Dates

include("src/utils.jl")
include("src/dst.jl")
include("src/models.jl")
include("src/figures.jl")

set_aog_theme!()

VARIABLES = [:Craving, :Calmness, :Valence, :SocialIsolation, :AlternativeRewards, :Beers]