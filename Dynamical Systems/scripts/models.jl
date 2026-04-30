include("../startup.jl")

df = d"CRC265 Dynamical Systems"

variables = [:BeersAR, add_suffixes(VARIABLES, ["AVG", "MASD"])...]

models = fit_logit_models(df, variables)

subsets = [[:, 1:2], [:, 3:5]]

analyze_models("models/NonDrinking.pdf", models; subsets)
analyze_models("models/NonDrinking.csv", models; subsets)

for variable in VARIABLES
    df_model = @chain df begin
        transform(:Participant => ByRow(string); renamecols = false)

        groupby(:Participant)
        transform(:State => label_phases => :Phase)
    end

    df_variable = @chain df_model begin
        select(:Participant, :Phase, variable)
        dropmissing
    end

    formula = (term(variable) ~ term(0) + term(:Phase) + (term(1) | term(:Participant)))

    model = fit(
        MixedModel, formula, df_variable;
        contrasts = Dict(:Phase => EffectsCoding(; base = "DrinkingAsUsual"))
    )

    df_means = @chain model begin
        emmeans
        sort(:Phase; by = x -> findfirst(isequal(x), first.(POLYGON_COLORS)))
    end

    df_p_values = @chain model begin
        empairs(; dof = dof_residual)
        subset(:Phase => ByRow(contains("DrinkingAsUsual")))
        transform(
            :Phase => ByRow(x -> replace(x, "DrinkingAsUsual" => "", " > " => ""));
            renamecols = false
        )
        select("Phase", "Pr(>|t|)")
    end

    df_summary = leftjoin(df_means, df_p_values; on = :Phase)

    save_table("models/Reverse Models " * string(variable) * ".pdf",
        ["Phase", "Mean", "SE", "Pr(>|t|)"], Matrix(df_summary), string(variable))
end

random_slopes_models = fit_logit_models(df, variables; random_slopes = true)

phases = ["EarlyPreNonDrinking", "LatePreNonDrinking",
    "NonDrinkingFirstWeek", "NonDrinkingSecondWeek", "NonDrinkingOngoingWeeks"]

df_figure = DataFrame()

for (i, variable) in enumerate(variables)
    for (j, phase) in enumerate(phases)
        slope = fixef(random_slopes_models[i, j])[2]

        random_slopes = @chain random_slopes_models[i, j] begin
            ranef
            first
            _[2, :]
            slope .+ _
        end

        df_figure = vcat(
            df_figure,
            DataFrame(
                :Variable => variable,
                :Phase => phase,
                :RandomSlopes => random_slopes
            )
        )
    end
end

figure = draw(
    data(df_figure) *
    mapping(
        :RandomSlopes;
        row = :Variable => presorted,
        col = :Phase => presorted,
        color = :Phase
    ) *
    visual(Hist),
    scales(Color = (; palette = POLYGON_COLORS));
    facet = (; linkxaxes = :none, linkyaxes = :none),
    axis = (; width = 200, height = 200),
    legend = (; show = false)
)

save("figures/models/Random Slopes.png", figure; px_per_unit = 3)