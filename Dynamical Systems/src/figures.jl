
####################################################################################################
# HELPER FUNCTIONS
####################################################################################################

function _determine_colors(phases, colors)
    @chain phases begin
        replace(colors...)
        replace(x -> x isa RGB ? (x, 0.2) : missing, _)
    end
end

function _make_polygon_dataframe(df, facet, variable, polygon_colors)
    @chain df begin
        groupby(facet)
        transform(
            variable => (x -> minimum(skipmissing(x); init = 0)) => :Min,
            variable => (x -> maximum(skipmissing(x); init = 0)) => :Max
        )

        transform(
            [:Day, :Min, :Max] => ByRow((day, min, max) -> rectangle(day - 0.5, day + 0.5, min, max)) => :Polygon,
            :Phase => (x -> _determine_colors(x, polygon_colors)) => :Color
        )
        dropmissing(:Color)
    end
end

####################################################################################################
# IMPLEMENTATIONS
####################################################################################################

const PALETTE = AlgebraOfGraphics.aog_theme().palette.color
const BLUE, ORANGE, GREEN, PURPLE, LIGHTBLUE, RED, YELLOW = PALETTE
const WHITE = parse(RGBf, "white")
const GRAY = parse(RGBf, "gray25")
const BLACK = parse(RGBf, "black")

const POLYGON_COLORS = [
    "EarlyPreNonDrinking" => LIGHTBLUE,
    "LatePreNonDrinking" => LIGHTBLUE,
    "NonDrinkingFirstWeek" => BLUE,
    "NonDrinkingSecondWeek" => BLUE,
    "NonDrinkingOngoingWeeks" => BLUE,
    "DrinkingAsUsual" => ORANGE
]

function rectangle(left, right, bottom, top)
    GeometryBasics.Polygon(Point2d[
        (left, bottom), (left, top), (right, top), (right, bottom)])
end

function draw_timeseries(df::DataFrame, variable::Symbol;
        facet = :Participant,
        layout = reshape([(y, x) for x in 1:2, y in 1:5], :),
        layout_sorter = sorter(unique(getproperty(df, facet))),
        ylabel = string(variable),
        polygon_colors = POLYGON_COLORS
)
    df_base = _make_base_dataframe(df, facet)
    df_poly = _make_polygon_dataframe(df_base, facet, variable, polygon_colors)
    df_raw = dropmissing(df_base, variable)

    draw(
        mapping(; layout = facet => layout_sorter) * (
            data(df_poly) * mapping(:Polygon; color = :Color => verbatim) * visual(Poly) +
            data(df_raw) * mapping(:Day, variable) * visual(Scatter; markersize = 1.5)
        ),
        scales(Layout = (; palette = layout));
        facet = (; linkxaxes = :none, linkyaxes = :none),
        axis = (; width = 325, height = 165, ylabel)
    )
end

function draw_timeseries(dir::AbstractString, df::DataFrame, variables::Vector{Symbol})
    participants = unique(df.Participant)
    groups = map(x -> participants[x], chunk(length(participants), 10))

    for (i, group) in enumerate(groups)
        df_group = subset(df, :Participant => ByRow(x -> x in group))

        for variable in variables
            figure = draw_timeseries(df_group, variable)

            save(joinpath(dir, string(variable) * string(i) * ".png"),
                figure; px_per_unit = 3)
        end
    end
end