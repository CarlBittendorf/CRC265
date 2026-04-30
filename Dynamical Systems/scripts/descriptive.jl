include("../startup.jl")

df = d"CRC265 Dynamical Systems"

# number of participants
length(unique(df.Participant))

df_nondrinking = @chain df begin
    subset(:State => ByRow(isequal("NonDrinking")))

    groupby([:Participant, :Episode])
    combine(nrow => :NumberOfDays)
end

# number of non-drinking episodes
nrow(df_nondrinking)

# average length of non-drinking episodes
mean(df_nondrinking.NumberOfDays)
std(df_nondrinking.NumberOfDays)

df_drinking = @chain df begin
    subset(:State => ByRow(isequal("DrinkingAsUsual")))

    groupby([:Participant, :Episode])
    combine(nrow => :NumberOfDays)
end

# number of drinking-as-usual episodes
nrow(df_drinking)

# average length of drinking-as-usual episodes
mean(df_drinking.NumberOfDays)
std(df_drinking.NumberOfDays)

figure = draw(
    data(df_nondrinking) *
    mapping(:NumberOfDays => "Length of latent relative non-drinking phases [days]") *
    visual(Hist; color = (BLUE, 0.5), bins = 0:7:343)
)

save("figures/paper/Episode Length.png", figure; px_per_unit = 3)

figure = @chain df begin
    transform(
        :Date => ByRow(dayofyear) => :DayOfYear,
        :State => (x -> replace(x,
            "DrinkingAsUsual" => "Latent drinking-as-usual",
            "NonDrinking" => "Latent relative non-drinking",
            missing => "Not assigned"
        ));
        renamecols = false
    )

    draw(
        data(_) *
        mapping(:DayOfYear => "Day of the year"; col = :State) *
        visual(Hist; color = (BLUE, 0.5), bins = 0:7:364);
        axis = (; width = 300, height = 300)
    )
end

save("figures/paper/Episode Occurence.png", figure; px_per_unit = 3)