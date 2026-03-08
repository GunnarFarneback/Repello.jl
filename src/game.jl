abstract type Player end

mutable struct HumanPlayer <: Player
end

mutable struct Game
    board::Matrix{Int}
    state::Matrix{Int}
    player_markers::Vector{String}
    players::Vector{Player}
    captures::Vector{Vector{Int}}
    number_of_rounds::Int
    round::Int
end

# A normal move has:
# (x, y): Current position.
# (dx, dy): Move direction.
# (target_x, target_y): Position after move.
#
# If the player has been pushed off the board:
# (x, y): (0, 0)
# (dx, dy): (0, 0)
# (target_x, target_y): A free starting position.
#
# In the rare case with no valid normal move:
# (x, y): Current position. Will leave a disk here.
# (dx, dy): (0, 0)
# (target_x, target_y): A free starting position.
#
# Move is also used for repelling pieces. Then
# (x, y): Current position of repelled piece
# (dx, dy): Repel direction.
# (target_x, target_y): Position after repel. (0, 0) if off the board.
struct Move
    x::Int
    y::Int
    dx::Int
    dy::Int
    target_x::Int
    target_y::Int
end

Move() = Move(0, 0, 0, 0, 0, 0)

Game(board, state) = Game(board, state, String[], Player[], Vector{Int}[], 5, 1)

function init_captures!(game::Game)
    for _ in game.player_markers
        push!(game.captures, [0, 0, 0])
    end
end

function choose_starting_positions!(game, interface)
    for i in eachindex(game.players)
        valid_starting_positions = find_starting_positions(game, false)
        player = game.players[i]
        x, y = choose_starting_position(player, game, interface, i,
                                        valid_starting_positions)
        game.state[y, x] = 3 + i
    end
end

function choose_starting_position(player::HumanPlayer, game, interface,
                                  player_number, valid_starting_positions)
    name = game.player_markers[player_number]
    message = "Choose starting position for player $(name)."
    TextInterface.choose_starting_position(game, interface, player_number,
                                           valid_starting_positions,
                                           message)
end

function choose_starting_position(player::Player, game, interface,
                                  player_number, valid_starting_positions)
    robot_choose_starting_position(player, game, interface, player_number,
                                   valid_starting_positions)
end

const starting_positions = sort(vcat(vec([(y, x) for x in 4:10, y in (4, 10)]),
                                     vec([(y, x) for x in (4, 10), y in 5:9])))

const neighborhood = vec([(y, x) for x in -1:1, y in -1:1 if (x, y) != (0, 0)])

function find_starting_positions(game, allow_neighbors)
    valid_positions = Tuple{Int, Int}[]
    state = game.state
    for position in starting_positions
        state[position...] != 0 && continue
        if allow_neighbors || all(==(0), (state[(position .+ n)...]
                                          for n in neighborhood))
            push!(valid_positions, position)
        end
    end
    return valid_positions
end

function play_game!(game, interface)
    for round in 1:game.number_of_rounds
        game.round = round
        for i in eachindex(game.players)
            player = game.players[i]
            valid_moves = find_valid_moves(game, i)
            move = choose_move(player, game, interface, i, valid_moves)
            make_move!(game, i, move, interface)
            while true
                conflicts = find_conflicts(game, i)
                isempty(conflicts) && break
                repel = choose_repel(player, game, interface, i, conflicts)
                make_repel!(game, i, repel, interface)
            end
        end
    end
end

function make_move!(game, player_number, move, interface)
    TextInterface.animate_move!(interface, game, player_number, move)
    if (move.dx, move.dy) != (0, 0)
        x, y = move.x, move.y
        x′, y′ = move.target_x, move.target_y
        game.state[y, x] = 1
        game.state[y′, x′] = 3 + player_number
    else
        x, y = move.target_x, move.target_y
        game.state[y, x] = 3 + player_number
        if (move.x, move.y) != (0, 0)
            game.state[move.y, move.x] = 1
        end
    end
end

function choose_move(player::HumanPlayer, game, interface, player_number,
                     valid_moves)
    return TextInterface.choose_move(game, interface, player_number,
                                     valid_moves)
end

function choose_move(player::Player, game, interface, player_number,
                     valid_moves)
    return robot_choose_move(player, game, interface, player_number,
                             valid_moves)
end

function make_repel!(game, player_number, move, interface)
    TextInterface.animate_repel!(interface, game, player_number, move)
    x, y = move.x, move.y
    x′, y′ = move.target_x, move.target_y
    if (x′, y′) == (0, 0)
        value = game.state[y, x]
        if value <= 3
            game.captures[player_number][value] += 1
        else
            game.captures[player_number][1] += 1
            opponent = value - 3
            for k in 3:-1:1
                if game.captures[opponent][k] > 0
                    game.captures[opponent][k] -= 1
                    game.captures[player_number][k] += 1
                    break
                end
            end
        end
    else
        (y, x) == (0, 0) && error(string(move))
        @assert (y, x) != (0, 0)
        @assert (y′, x′) != (0, 0)
        game.state[y′, x′] = game.state[y, x]
    end
    game.state[y, x] = 0

end    

function choose_repel(player::HumanPlayer, game, interface, player_number,
                      conflicts)
    TextInterface.choose_repel(game, interface, player_number, conflicts)
end

function choose_repel(player::Player, game, interface, player_number,
                      conflicts)
    robot_choose_repel(player, game, interface, player_number, conflicts)
end

function find_valid_moves(game, player_number)
    moves = Move[]
    (; board, state) = game
    # Find where the player is placed.
    I = findfirst(==(3 + player_number), state)
    if !isnothing(I)
        # Regular move.
        y = I[1]
        x = I[2]
        for direction in neighborhood
            dy, dx = direction
            y′ = y + dy
            x′ = x + dx
            (y′ in axes(state, 1) && x′ in axes(state, 2)) || continue
            state[y′, x′] == 0 || continue
            number_of_steps = board[y′, x′] - 1
            while number_of_steps > 0
                y′ += dy
                x′ += dx
                if x′ == 0
                    x′, dx = 2, 1
                end
                if x′ == 14
                    x′, dx = 12, -1
                end
                if y′ == 0
                    y′, dy = 2, 1
                end
                if y′ == 14
                    y′, dy = 12, -1
                end
                state[y′, x′] == 0 || break
                (y′, x′) == (y, x) && break
                number_of_steps -= 1
            end
            if number_of_steps == 0
                push!(moves, Move(x, y, reverse(direction)..., x′, y′))
            end
        end
    end
    if isempty(moves)
        # Either player had been pushed off the board or has no valid
        # regular move. In both cases we use a free starting position
        # instead. But in the case of a no valid regular move we leave
        # a disk where we are, so we can't play there.
        x, y = 0, 0
        if !isnothing(I)
            y = I[1]
            x = I[2]
        end

        for (y′, x′) in find_starting_positions(game, true)
            if (x′, y′) != (x, y)
                push!(moves, Move(x, y, 0, 0, x′, y′))
            end
        end
    end
    return moves
end

function find_conflicts(game, player_number)
    state = game.state
    moves = Move[]
    for y in axes(state, 1)
        for x in axes(state, 2)
            state[y, x] == 0 && continue
            for direction in neighborhood
                dy, dx = direction
                y′ = y + dy
                x′ = x + dx
                (y′ in axes(state, 1) && x′ in axes(state, 2)) || continue
                state[y′, x′] == 0 && continue
                y′′ = y - dy
                x′′ = x - dx
                outside = y′′ ∉ axes(state, 1) || x′′ ∉ axes(state, 2)
                if outside
                    if state[y, x] != player_number + 3
                        push!(moves, Move(x, y, -dx, -dy, 0, 0))
                    end
                elseif state[y′′, x′′] == 0
                    push!(moves, Move(x, y, -dx, -dy, x′′, y′′))
                end
            end
        end
    end
    sort!(moves, by = move -> (3 * move.y + move.dy,
                               3 * move.x + move.dx))
    return moves
end
