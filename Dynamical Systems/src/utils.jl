
####################################################################################################
# HELPER FUNCTIONS
####################################################################################################

function _label_phase(states, i)
    state = states[i]

    if ismissing(state)
        return missing

    elseif state == "NonDrinking"
        # index of the last day that was not part of the current non-drinking episode
        last_loc_day = findprev(x -> ismissing(x) || x == "DrinkingAsUsual", states, i)

        # determine the index of the first day of the current non-drinking episode
        if isnothing(last_loc_day)
            first_episode_day = 1
        else
            first_episode_day = last_loc_day + 1
        end

        if i - first_episode_day < 7
            return "NonDrinkingFirstWeek"
        elseif i - first_episode_day < 14
            return "NonDrinkingSecondWeek"
        else
            return "NonDrinkingOngoingWeeks"
        end

    else
        # index of the next day that is part of a non-drinking episode
        next_episode_day = findnext(x -> !ismissing(x) && x == "NonDrinking", states, i)

        if !isnothing(next_episode_day)
            state = states[next_episode_day]

            if next_episode_day - i <= 7
                return "LatePreNonDrinking"
            elseif next_episode_day - i <= 14
                return "EarlyPreNonDrinking"
            end
        end

        return "DrinkingAsUsual"
    end
end

function _make_base_dataframe(df, facet)
    @chain df begin
        groupby(facet)
        transform(
            :Date => enumerate_days => :Day,
            :State => label_phases => :Phase
        )
    end
end

####################################################################################################
# IMPLEMENTATIONS
####################################################################################################

label_phases(states) = map(i -> _label_phase(states, i), eachindex(states))

Distributions.logpdf(::Distributions.Categorical, ::Missing) = 1

function categorize_drinking(grams)
    ismissing(grams) && return missing

    if grams == 0
        return 1
    else
        return 2
    end
end

function add_suffixes(variables, suffixes)
    vcat((map(x -> Symbol(string(x) * suffix), variables) for suffix in suffixes)...)
end