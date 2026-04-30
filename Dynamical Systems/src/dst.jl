
function rolling(f, x; n, min_n = n, drop_missings = true)
    values = repeat(Union{Missing, Float64}[missing], length(x))

    for i in (min_n + 1):length(x)
        start = max(1, i - n)

        if drop_missings
            y = collect(skipmissing(x[start:(i - 1)]))

            if length(y) >= min_n
                values[i] = f(y)
            end
        else
            values[i] = f(x[start:(i - 1)])
        end
    end

    return values
end

function auto_correlation(data)
    # remove missings and convert indices and values to a common type
    x, y = @chain begin
        skipmissings(eachindex(data), data)
        collect.(_)
        convert.(Vector{Float64}, _)
    end

    # detrend the data using local polynomial regression
    N = length(data)
    grid = LocalPoly.GridData((1.0:N,), zeros(N), zeros(N))
    linear_binning!(grid, x, y)
    trend = first.(lpreg(grid; h = 10))
    detrended = data .- trend

    rolling(detrended; n = 15, min_n = 8, drop_missings = false) do values
        # the current and previous days cannot be missing
        if all(!ismissing, values[(end - 1):end])
            x, y = collect.(skipmissings(values, ShiftedArrays.lag(values)))

            # at least 7 non-missing pairs are needed
            if length(x) >= 7 && var(x) > 0 && var(y) > 0
                return cor(x, y)
            end
        end

        return missing
    end
end

log_variance(data) = rolling(x -> log(1 + var(x)), data; n = 14, min_n = 7)

average(data) = rolling(mean, data; n = 14, min_n = 4)

log_variance7(data) = rolling(x -> log(1 + var(x)), data; n = 7, min_n = 4)

average7(data) = rolling(mean, data; n = 7, min_n = 4)

function mean_squared_successive_differences(data)
    rolling(x -> mean(abs2, diff(x)), data; n = 14, min_n = 7)
end

function masd(data)
    rolling(x -> mean(abs, diff(x)), data; n = 14, min_n = 4)
end

function asd(data)
    values = repeat(Union{Missing, Float64}[missing], length(data))

    for i in eachindex(data)
        x = @chain data[max(1, i - 3):i] begin
            skipmissing
            collect
            last(2)
        end

        if length(x) == 2
            values[i] = abs(only(diff(x)))
        end
    end

    return values
end

function dynamical_systems_theory(x)
    [log_variance(x) average(x) log_variance7(x) average7(x) mean_squared_successive_differences(x)]
end

function dynamical_systems_theory(df::DataFrame, variables::AbstractVector{Symbol})
    outputs = map(
        x -> Symbol.([x * suffix
                      for suffix in ["LNVAR", "AVG", "LNVAR7", "AVG7", "MSSD"]]),
        string.(variables)
    )

    @chain df begin
        groupby(:Participant)
        transform(variables .=> dynamical_systems_theory .=> outputs)
    end
end