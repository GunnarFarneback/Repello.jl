using Repello: create_board, Game, Move, find_conflicts
import Random

@testset "generate moves" begin
    game = Game(create_board()...)
    game.state = [0  0  4  0  0  0  0  0  0  0  0  0  0
                  0  1  0  0  0  0  2  0  0  0  0  1  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  1  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  2  0  0  0  0  3  0  0  0  0  2  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  1  0  0  0  0  2  0  0  0  0  1  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0]

    moves = find_conflicts(game, 1)
    @test Set(moves) == Set((Move(2, 2, -1, 1, 1, 3),))

    moves = find_conflicts(game, 2)
    @test Set(moves) == Set((Move(2, 2, -1, 1, 1, 3),
                             Move(3, 1, 1, -1, 0, 0)))

    game.state = [0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  1  0  0  0  0  2  0  0  0  0  1  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  4  1  0  0  0  0  0  0  0  0  0
                  0  2  1  5  0  0  3  0  0  0  0  2  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0
                  0  1  0  0  0  0  2  0  0  0  0  1  0
                  0  0  0  0  0  0  0  0  0  0  0  0  0]

    moves = find_conflicts(game, 1)
    @test Set(moves) == Set((Move(3, 6, -1, -1, 2, 5),
                             Move(3, 6, 0, -1, 3, 5),
                             Move(3, 6, 1, -1, 4, 5),
                             Move(3, 6, -1, 0, 2, 6),
                             Move(4, 6, 0, -1, 4, 5),
                             Move(4, 6, 1, -1, 5, 5),
                             Move(4, 6, 1, 0, 5, 6),
                             Move(2, 7, -1, 0, 1, 7),
                             Move(2, 7, -1, 1, 1, 8),
                             Move(3, 7, -1, 1, 2, 8),
                             Move(3, 7, 0, 1, 3, 8),
                             Move(4, 7, 1, 0, 5, 7),
                             Move(4, 7, 0, 1, 4, 8),
                             Move(4, 7, 1, 1, 5, 8)))
end
