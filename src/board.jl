function create_board(N = 13)
    board = fill(0, 13, 13)
    numbers = fill(1, 7)
    coords = CartesianIndices(board)
    n, w, nw, sw = CartesianIndex.(((-1, 0), (0, -1), (-1, -1), (1, -1)))
    for I in coords
        neighbors = Int[]
        diagonal_neighbors = Int[]
        I + w in coords && push!(neighbors, board[I + w])
        I + n in coords && push!(neighbors, board[I + n])
        I + nw in coords && push!(diagonal_neighbors, board[I + nw])
        I + sw in coords && push!(diagonal_neighbors, board[I + sw])
        k = draw_number(numbers, neighbors, diagonal_neighbors)
        board[I] = k
        numbers[k] -= 1
        if count(>(0), numbers) < 5
            numbers .+= 1
        end
    end

    state = fill(0, 13, 13)
    state[[2, 12], [2, 12]] .= 1
    state[2, 7] = 2
    state[7, 2] = 2
    state[12, 7] = 2
    state[7, 12] = 2
    state[7, 7] = 3

    return board, state
end

function draw_number(numbers, neighbors, diagonal_neighbors)
    numbers = copy(numbers)
    numbers[neighbors] .= 0
    for i in diagonal_neighbors
        numbers[i] ÷= 2
    end
    k = rand(1:sum(numbers))
    return findfirst(>=(k), cumsum(numbers))
end
