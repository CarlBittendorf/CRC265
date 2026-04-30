function (; var"data#CRC265 Forms")
    # probability of transitioning to the same state
    θ = 0.99

    # transition matrix
    T = [θ (1-θ); (1-θ) θ]

    # create a Hidden Markov model
    hmm = HMM(
        softmax(ones(2)),
        copy(T),
        [
            Distributions.Categorical([0.95, 0.05]),
            Distributions.Categorical([0.4, 0.6])
        ]
    )

    # determine the most probable state sequence using the Viterbi filter
    function detect_states(x)
        classification, _ = viterbi(hmm, x)

        return ifelse.(classification .== 1, "NonDrinking", "DrinkingAsUsual")
    end

    names_avg = add_suffixes(VARIABLES[1:5], ["AVG"])
    names_masd = add_suffixes(VARIABLES, ["MASD"])

    @chain var"data#CRC265 Forms" begin
        # add missing rows
        transform(:Date => ByRow(DateTime) => :DateTime)
        fill_periods(Year(1), Day(1); groupcols = [:Participant])
        transform(:DateTime => ByRow(Date) => :Date)
        select(Not(:DateTime))

        # calculate compliance
        groupby(:Participant)
        transform(:GramsAlcohol => (x -> mean(.!ismissing.(x))) => :Compliance)

        # select participants with a compliance of at least 65%
        subset(:Compliance => ByRow(x -> x >= 0.65))

        # categorize grams of alcohol into abstinence and drinking
        transform(:GramsAlcohol => ByRow(categorize_drinking) => :Observation)

        # classify hidden states of non-drinking and drinking using a Viterbi filter
        groupby(:Participant)
        transform(:Observation => detect_states => :State; ungroup = false)
        transform(:State => count_changes => :Changes)

        # remove participants with no state changes
        subset(:Changes => ByRow(x -> x > 0))

        # calculate the average amount of alcohol consumed during drinking-as-usual days
        groupby(:Participant)
        transform(
            :State => enumerate_clusters => :Episode,
            [:GramsAlcohol, :State] => ((grams, state) -> mean(skipmissing(grams[state .== "DrinkingAsUsual"]))) => :MeanGramsAlcoholDrinkingAsUsual
        )

        # calculate the average amount of alcohol consumed during each episode
        groupby([:Participant, :Episode])
        transform(:GramsAlcohol => mean ∘ skipmissing => :MeanGramsAlcoholEpisode)

        # use only non-drinking episodes where the average amount of alcohol consumed is 20% or less than during drinking-as-usual episodes
        transform(
            [:State, :MeanGramsAlcoholDrinkingAsUsual, :MeanGramsAlcoholEpisode]
        => ByRow((state, usual, episode) -> isequal(state, "DrinkingAsUsual") || episode == 0 || (episode / usual <= 0.2) ? state : missing) => :State
        )

        # use only non-drinking episodes that are at least 14 days long
        groupby([:Participant, :Episode])
        transform(
            :State => (x -> (isequal(first(x), "NonDrinking") && length(x) < 14) ? missing :
                            first(x));
            renamecols = false
        )

        # ensure that each participant has non-drinking and drinking-as-usual episodes
        groupby(:Participant)
        subset(
            :State => (x -> any(isequal("NonDrinking"), x) &&
                any(isequal("DrinkingAsUsual"), x));
            ungroup = false
        )
        transform(:State => label_phases => :Phase)

        # change unit to 0.5 l beer
        transform(:GramsAlcohol => ByRow(x -> x / 20) => :Beers)

        # calculate dynamical systems theory variables
        groupby(:Participant)
        transform(
            :Beers => auto_correlation => :BeersAR,
            VARIABLES[1:5] .=> average .=> names_avg,
            :Beers => (x -> rolling(mean, x; n = 14, min_n = 7)) => :BeersAVG,
            VARIABLES .=> masd .=> names_masd;
            ungroup = false
        )

        # center variables within-subject
        transform(
            [names_avg..., names_masd...] .=> (x -> x .- mean(skipmissing(x)));
            renamecols = false
        )
    end
end