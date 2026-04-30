include("../startup.jl")

df = d"CRC265 Dynamical Systems"

draw_timeseries("figures/phases", df, [:GramsAlcohol])

df_figure = @chain df begin
    dropmissing(:Phase)
    subset(:Phase => ByRow(x -> !(x in ["DrinkingAsUsual", "NonDrinkingOngoingWeeks"])))

    groupby(:Participant)
    transform([:Phase, :Episode] => ByRow((phase, i) -> contains(phase, "Prodromal") ? i + 1 : i) => :Episode)

    groupby([:Participant, :Episode])
    transform(
        groupindices => :EpisodeIndex,
        :Date => (x -> (29 - length(x)):28) => :Day
    )

    transform([:Participant, :EpisodeIndex] => ByRow((participant, i) -> "$participant ($i)") => :NonDrinkingEpisode)
end

for variable in VARIABLES
    figure = @chain df_figure begin
        dropmissing(variable)

        groupby(:NonDrinkingEpisode)
        subset(variable => (x -> var(x) > 0))

        draw(
            data(_) * mapping(:Day, variable; layout = :NonDrinkingEpisode) *
            (visual(Scatter) + linear());
            facet = (; linkyaxes = :none),
            axis = (; width = 300, height = 200)
        )
    end

    save(joinpath("figures", "descriptive", string(variable) * ".png"),
        figure; px_per_unit = 3)
end