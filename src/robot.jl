mutable struct RandomRobot <: Player
    previous_repels::Dict{Matrix{Int}, Set{Move}}
    last_repel::Move
end

RandomRobot() = RandomRobot(Dict{Matrix{Int}, Set{Move}}(), Move())

function robot_choose_starting_position(robot::RandomRobot, game, interface,
                                        player_number, valid_positions)
    return reverse(rand(valid_positions))
end

function robot_choose_move(robot::RandomRobot, game, interface, player_number,
                           valid_moves)
    empty!(robot.previous_repels)
    robot.last_repel = Move()
    return rand(valid_moves)
end

function robot_choose_repel(robot::RandomRobot, game, interface, player_number,
                            conflicts)
    length(conflicts) == 1 && return only(conflicts)
    reverse_of_last_repel = reverse_repel(robot.last_repel)
    filter!(!=(reverse_of_last_repel), conflicts)
    length(conflicts) == 1 && return only(conflicts)
    previous = get!(robot.previous_repels, copy(game.state), Set{Move}())
    if !isempty(previous)
        conflicts′ = setdiff(conflicts, previous)
    else
        conflicts′ = conflicts
    end
    if !isempty(conflicts′)
        repel = rand(conflicts′)
    else
        repel = rand(conflicts)
    end
    push!(robot.previous_repels[game.state], repel)
    return repel
end

function reverse_repel(move)
    (;x, y, dx, dy, target_x, target_y) = move
    return Move(target_x, target_y, -dx, -dy, x, y)
end
