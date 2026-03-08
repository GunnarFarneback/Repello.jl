import Crossterm

# Crossterm doesn't need any interface object or explicit state, but
# some other future backend, e.g. a graphic library, might. So for
# architectural purposes, let's lug around this empty shell.
struct Interface
end

function start_interface()
    Crossterm.alternate_screen(true)
    Crossterm.hide()
    Crossterm.raw_mode(true)
    Crossterm.title("Repello")
    return Interface()
end

function stop_interface(interface::Interface)
    Crossterm.alternate_screen(false)
    Crossterm.show()
    Crossterm.raw_mode(false)
end

move_to(x, y) = Crossterm.to(; x, y)
move_to_board(y, x, dy = 0, dx = 0) = move_to(3 * x - 1 + dx, 3 * y + dy)

function print_at(x, y, c)
    move_to(x, y)
    Crossterm.print(c)
end

print_at_board(y, x, c, dy = 0, dx = 0) = print_at(3 * x - 1 + dx,
                                                   3 * y + dy, c)

function cursor_board_position()
    position = Crossterm.position()
    x = (position.x + 2) ÷ 3
    y = (position.y + 1) ÷ 3
    dx = position.x - (3 * x - 1)
    dy = position.y - (3 * y)
    return x, y, dx, dy
end

function relative_cursor_board_position(x, y)
    position = Crossterm.position()
    return position.x - (3 * x - 1), position.y - (3 * y)
end

# Returns (character, foreground, background).
function piece_graphics(board, state, player_markers)
    state == 0 && return (string(board), :default, :default)
    state == 1 && return ("●", :default, :default)
    state == 2 && return ("●", :dark_grey, :default)
    state == 3 && return ("●", :yellow, :default)
    return (player_markers[state - 3], :default, :magenta)
end

function draw_board(interface::Interface, game)
    Crossterm.clear()
    (; board, state, player_markers) = game
    for i in axes(board, 1)
        for j in axes(board, 2)
            if (4 <= i <= 10 && j in (4, 10)) || (4 <= j <= 10 && i in (4, 10))
                Crossterm.background((r = 0x00, g = 0x3f, b = 0x00))
            end
            c, foreground, background = piece_graphics(board[i, j], state[i, j],
                                                       player_markers)
            foreground == :default || Crossterm.foreground(foreground)
            background == :default || Crossterm.background(background)
            print_at_board(i, j, c)
            Crossterm.reset_color()
        end
    end
    Crossterm.background((r = 0x00, g = 0x3f, b = 0x00))
    for t in 11:27
        mod(t, 3) == 1 && continue
        for coord in ((10, t), (28, t), (t, 10), (t, 28))
            print_at((coord .+ (1, 2))..., " ")
        end
    end
    Crossterm.reset_color()
    print_at_board(1, 15, "Round $(game.round)/$(game.number_of_rounds)")

    print_at_board(3, 15, "captures")
    scores = fill((0, 0, 0, 0, 0), length(game.players))
    for (i, captures) in enumerate(game.captures)
        name = game.player_markers[i]
        player_info = name * ":"
        print_at_board(3, 15, player_info, i)
        scores[i] = (i, captures' * [1, 3, 5], reverse(captures)...)
        disks = fill(3, captures[3])
        append!(disks, fill(2, captures[2]))
        append!(disks, fill(1, captures[1]))
        for (j, disk) in enumerate(disks)
            if disk == 3
                Crossterm.foreground(:yellow)
            elseif disk == 2
                Crossterm.foreground(:dark_grey)
            end
            print_at_board(3, 16, "●", i, j - 1)
            Crossterm.reset_color()
        end
    end
    print_at_board(7, 15, "score")
    sort!(scores, by = score -> score[2:end], rev = true)
    for j in eachindex(scores)
        (i, score) = scores[j]
        name = game.player_markers[i]
        player_info = string(name, ": ", score)
        print_at_board(7, 15, player_info, j)
    end
end

function choose_number_of_players(interface)
    print_at(0, 0, "Choose number of players.")
    print_at(0, 5, "Move with left/right arrows, select with Enter.")
    for i in 1:8
        print_at(3 * i - 2, 2, string(i))
    end
    number_of_players = 4
    Crossterm.show()
    while true
        move_to(3 * number_of_players - 2, 2)
        event = Crossterm.read()
        if event.data.code == "Enter"
            break
        elseif event.data.code == "Left"
            number_of_players = max(number_of_players - 1, 1)
        elseif event.data.code == "Right"
            number_of_players = min(number_of_players + 1, 8)
        elseif event.data.code == "c" && "CONTROL" in event.data.modifiers
            throw(InterruptException())
        end
    end
    Crossterm.hide()
    Crossterm.clear()
    return number_of_players
end

function choose_number_of_rounds(interface, game)
    number_of_players = length(game.players)
    print_at(0, 0, "Choose number of players.")
    print_at(3 * number_of_players - 2, 2, string(number_of_players))
    print_at(0, 4, "Choose number of rounds.")
    print_at(0, 9, "Move with left/right arrows, select with Enter.")
    for i in 1:20
        print_at(3 * i - 2, 6, string(i))
    end
    number_of_players = length(game.players)
    number_of_rounds = [20, 10, 8, 7, 6, 6, 5, 5][number_of_players]
    Crossterm.show()
    while true
        move_to(3 * number_of_rounds - 2, 6)
        event = Crossterm.read()
        if event.data.code == "Enter"
            break
        elseif event.data.code == "Left"
            number_of_rounds = max(number_of_rounds - 1, 1)
        elseif event.data.code == "Right"
            number_of_rounds = min(number_of_rounds + 1, 20)
        elseif event.data.code == "c" && "CONTROL" in event.data.modifiers
            throw(InterruptException())
        end
    end
    Crossterm.hide()
    Crossterm.clear()
    return number_of_rounds
end

function choose_starting_position(game, interface, player_number,
                                  valid_positions, message)
    draw_board(interface, game)

    Crossterm.background(:dark_green)
    for (y, x) in valid_positions
        print_at_board(y, x, string(game.board[y, x]))
    end
    Crossterm.reset_color()
    print_at(0, 0, message)
    print_at(0, 42, "Move with arrows or tab/shift+tab. Select with Enter.")
    move_to_board(first(valid_positions)...)
    Crossterm.show()
    Crossterm.blinking(true)
    while true
        event = Crossterm.read()
        if event.data.code == "Enter"
            x, y = cursor_board_position()
            if (y, x) in valid_positions
                Crossterm.blinking(false)
                Crossterm.hide()
                return x, y
            end
        elseif event.data.code == "Left"
            if Crossterm.position().x >= 4
                Crossterm.left()
                Crossterm.left()
                Crossterm.left()
            end
        elseif event.data.code == "Right"
            if Crossterm.position().x <= 36
                Crossterm.right()
                Crossterm.right()
                Crossterm.right()
            end
        elseif event.data.code == "Up"
            if Crossterm.position().y >= 6
                Crossterm.up()
                Crossterm.up()
                Crossterm.up()
            end
        elseif event.data.code == "Down"
            if Crossterm.position().y <= 38
                Crossterm.down()
                Crossterm.down()
                Crossterm.down()
            end
        elseif event.data.code == "Tab"
            x, y = cursor_board_position()
            i = findfirst(>((y, x)), valid_positions)
            if isnothing(i)
                new_position = first(valid_positions)
            else
                new_position = valid_positions[i]
            end
            move_to_board(new_position...)
        elseif event.data.code == "BackTab"
            x, y = cursor_board_position()
            i = findlast(<((y, x)), valid_positions)
            if isnothing(i)
                new_position = last(valid_positions)
            else
                new_position = valid_positions[i]
            end
            move_to_board(new_position...)
        elseif event.data.code == "c" && "CONTROL" in event.data.modifiers
            throw(InterruptException())            
        end
    end
end

function choose_move(game, interface, player_number, valid_moves)
    draw_board(interface, game)

    Crossterm.show()
    Crossterm.blinking(true)
    if isempty(valid_moves)
        global dbg = (game, player_number)
    end
    move = first(valid_moves)
    if (move.dx, move.dy) != (0, 0)
        move = choose_regular_move(game, interface, player_number, valid_moves)
    else
        valid_positions = [(move.target_y, move.target_x)
                           for move in valid_moves]
        name = game.player_markers[player_number]
        if (move.x, move.y) == (0, 0)
            message = "Player $(name) was pushed off the board. Choose a starting position."
        else
            message = "No valid move for player $(name). Choose a starting position."
        end
        x, y = choose_starting_position(game, interface, player_number,
                                        valid_positions, message)
        move = only(filter(move -> (move.target_x, move.target_y) == (x, y),
                           valid_moves))
    end
    Crossterm.blinking(false)
    Crossterm.hide()
    return move
end

const arrows = Dict((-1, -1) => "↖",
                    (-1,  0) => "↑",
                    (-1,  1) => "↗",
                    ( 0, -1) => "←",
                    ( 0,  1) => "→",
                    ( 1, -1) => "↙",
                    ( 1,  0) => "↓",
                    ( 1,  1) => "↘")

function choose_regular_move(game, interface, player_number, valid_moves)
    draw_board(interface, game)

    Crossterm.foreground(:dark_green)
    for move in valid_moves
        (; x, y, dx, dy) = move
        print_at_board(y, x, arrows[(dy, dx)], dy, dx)
    end
    Crossterm.reset_color()
    name = game.player_markers[player_number]
    print_at(0, 0, "Choose move direction for player $(name).")
    print_at(0, 42, "Move with arrows or tab/shift+tab. Select with Enter.")
    (; x, y, dx, dy) = first(valid_moves)
    move_to_board(y, x, dy, dx)
    while true
        event = Crossterm.read()
        dx′, dy′ = relative_cursor_board_position(x, y)
        if event.data.code == "Enter"
            for move in valid_moves
                if (move.dx, move.dy) == (dx′, dy′)
                    Crossterm.blinking(false)
                    Crossterm.hide()
                    return move
                end
            end
        elseif event.data.code == "Left"
            if dx′ >= 0
                Crossterm.left()
            end
        elseif event.data.code == "Right"
            if dx′ <= 0
                Crossterm.right()
            end
        elseif event.data.code == "Up"
            if dy′ >= 0
                Crossterm.up()
            end
        elseif event.data.code == "Down"
            if dy′ <= 0
                Crossterm.down()
            end
        elseif event.data.code == "Tab"
            dy′′ = first(valid_moves).dy
            dx′′ = first(valid_moves).dx
            for move in valid_moves
                if (move.dy, move.dx) > (dy′, dx′)
                    dy′′, dx′′ = move.dy, move.dx
                    break
                end
            end
            move_to_board(y, x, dy′′, dx′′)
        elseif event.data.code == "BackTab"
            dy′′ = last(valid_moves).dy
            dx′′ = last(valid_moves).dx
            for move in reverse(valid_moves)
                if (move.dy, move.dx) < (dy′, dx′)
                    dy′′, dx′′ = move.dy, move.dx
                    break
                end
            end
            move_to_board(y, x, dy′′, dx′′)
        elseif event.data.code == "c" && "CONTROL" in event.data.modifiers
            throw(InterruptException())            
        end
    end
end

function choose_repel(game, interface, player_number, conflicts)
    draw_board(interface, game)

    Crossterm.show()
    Crossterm.blinking(true)
    move = _choose_repel(game, interface, player_number, conflicts)
    Crossterm.blinking(false)
    Crossterm.hide()
    return move
end

function _choose_repel(game, interface, player_number, conflicts)
    draw_board(interface, game)

    Crossterm.foreground(:dark_green)
    for move in conflicts
        (; x, y, dx, dy) = move
        print_at_board(y, x, arrows[(dy, dx)], dy, dx)
    end
    Crossterm.reset_color()
    name = game.player_markers[player_number]
    print_at(0, 0, "Choose which disk to repel for player $(name).")
    print_at(0, 42, "Move with arrows or tab/shift+tab. Select with Enter.")
    (; x, y, dx, dy) = first(conflicts)
    move_to_board(y, x, dy, dx)
    while true
        event = Crossterm.read()
        x, y, dx, dy = cursor_board_position()
        if event.data.code == "Enter"
            for move in conflicts
                if (move.x, move.y, move.dx, move.dy) == (x, y, dx, dy)
                    Crossterm.blinking(false)
                    Crossterm.hide()
                    return move
                end
            end
        elseif event.data.code == "Left"
            if (x, dx) > (1, -1)
                Crossterm.left()
            end
        elseif event.data.code == "Right"
            if (x, dx) < (13, 1)
                Crossterm.right()
            end
        elseif event.data.code == "Up"
            if (y, dy) > (1, -1)
                Crossterm.up()
            end
        elseif event.data.code == "Down"
            if (y, dy) < (13, 1)
                Crossterm.down()
            end
        elseif event.data.code == "Tab"
            y′ = first(conflicts).y
            x′ = first(conflicts).x
            dy′ = first(conflicts).dy
            dx′ = first(conflicts).dx
            for move in conflicts
                if ((3 * move.y + move.dy, 3 * move.x + move.dx) >
                    (3 * y + dy, 3 * x + dx))

                    y′, x′, dy′, dx′ = move.y, move.x, move.dy, move.dx
                    break
                end
            end
            move_to_board(y′, x′, dy′, dx′)
        elseif event.data.code == "BackTab"
            y′ = last(conflicts).y
            x′ = last(conflicts).x
            dy′ = last(conflicts).dy
            dx′ = last(conflicts).dx
            for move in reverse(conflicts)
                if ((3 * move.y + move.dy, 3 * move.x + move.dx) <
                    (3 * y + dy, 3 * x + dx))

                    y′, x′, dy′, dx′ = move.y, move.x, move.dy, move.dx
                    break
                end
            end
            move_to_board(y′, x′, dy′, dx′)
        elseif event.data.code == "c" && "CONTROL" in event.data.modifiers
            throw(InterruptException())            
        end
    end
end

function finish_game(game, interface)
    draw_board(interface, game)

    winners = format_winners(game, find_winners(game))
    print_at(0, 0, "$(winners). Play again?")
    print_at(0, 42, "Move with left/right arrows, select with Enter.")

    play_again = true
    while true
        play_again && Crossterm.background(:dark_green)
        print_at(0, 1, "yes")
        Crossterm.reset_color()
        play_again || Crossterm.background(:dark_green)
        print_at(5, 1, "no")
        Crossterm.reset_color()
        
        while true
            event = Crossterm.read()
            if event.data.code == "Enter"
                Crossterm.clear()
                return play_again
            elseif event.data.code == "Left" && !play_again
                play_again = true
                break
            elseif event.data.code == "Right" && play_again
                play_again = false
                break
            elseif event.data.code == "c" && "CONTROL" in event.data.modifiers
                throw(InterruptException())
            end
        end
    end
end

function find_winners(game)
    # TODO: Refactor with draw_board
    scores = fill((0, 0, 0, 0, 0), length(game.players))
    for (i, captures) in enumerate(game.captures)
        scores[i] = (i, captures' * [1, 3, 5], reverse(captures)...)
    end
    sort!(scores, by = score -> score[2:end], rev = true)
    return [scores[i][1] for i in eachindex(game.players)
            if scores[i][2:end] == scores[1][2:end]]
end

function format_winners(game, winners)
    names = join(game.player_markers[winners], ", ", " and ")
    length(winners) == 1 && return "Player $(names) wins"
    return "Players $(names) tie for the win"
end

function animate_move!(interface, game, player_number, move)
    draw_board(interface, game)
    (; x, y, dx, dy, target_x, target_y) = move
    Crossterm.background(:magenta)
    p = game.player_markers[player_number]
    if (dx, dy) != (0, 0)
        num_steps = game.board[y + dy, x + dx]
        c = "●"
        for _ in 1:num_steps
            if !(1 <= x + dx <= 13)
                dx = -dx
            end
            if !(1 <= y + dy <= 13)
                dy = -dy
            end
            print_at_board(y, x, c)
            x += dx
            y += dy
            c = string(game.board[y, x])
            print_at_board(y, x, p, -2 * dy, -2 * dx)
            sleep(0.25)
            print_at_board(y, x, " ", -2 * dy, -2 * dx)
            print_at_board(y, x, p, -dy, -dx)
            sleep(0.25)
            print_at_board(y, x, " ", -dy, -dx)
            print_at_board(y, x, p)
            sleep(0.25)
        end
        @assert (x, y) == (target_x, target_y)
        sleep(1)
    else
        if (x, y) != (0, 0)
            print_at_board(y, x, "●")
            sleep(1)
        end
        print_at_board(target_y, target_x, p)
        sleep(1)
    end
    Crossterm.reset_color()
end

function animate_repel!(interface, game, player_number, move)
    draw_board(interface, game)

    (; x, y, dx, dy, target_x, target_y) = move
    c, foreground, background =
        piece_graphics(game.board[y, x], game.state[y, x], game.player_markers)

    for step in 0:2
        foreground == :default || Crossterm.foreground(foreground)
        Crossterm.background(:red)
        print_at_board(y, x, c, step * dy, step * dx)
        Crossterm.reset_color()
        sleep(0.2)
        Crossterm.background(:red)
        if step == 0
            print_at_board(y, x, string(game.board[y, x]))
        else
            print_at_board(y, x, " ", step * dy, step * dx)
        end
    end
    if (target_x, target_y) != (0, 0)
        foreground == :default || Crossterm.foreground(foreground)
        Crossterm.background(:red)
        print_at_board(target_y, target_x, c)
    end
    sleep(0.25)
    Crossterm.reset_color()
end
