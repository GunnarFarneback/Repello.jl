module Repello
using Random

include("board.jl")

module TextInterface
include("crossterm.jl")
end

include("game.jl")
include("robot.jl")

function setup_game!(game, interface)
    number_of_players = TextInterface.choose_number_of_players(interface)
    append!(game.player_markers,
            [string('A' + i - 1) for i in 1:number_of_players])
    push!(game.players, HumanPlayer())
    for i in 2:number_of_players
        push!(game.players, RandomRobot())
    end
    number_of_rounds = TextInterface.choose_number_of_rounds(interface, game)
    game.number_of_rounds = number_of_rounds
end

function main()
    Random.seed!(1)
    interface = TextInterface.start_interface()
    local game
    try
        while true
            board, state = create_board()
            game = Game(board, state)
            setup_game!(game, interface)
            init_captures!(game)
            choose_starting_positions!(game, interface)
            play_game!(game, interface)
            TextInterface.finish_game(game, interface) || break
        end
    catch e
        e isa InterruptException || rethrow(e)
    finally
        TextInterface.stop_interface(interface)
    end
    game.state
end

@static if VERSION >= v"1.11"
    function (@main)(ARGS)
        main()
        return
    end
end

end
