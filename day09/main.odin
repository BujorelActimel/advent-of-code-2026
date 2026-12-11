package main

import "core:math"
import "core:fmt"
import "core:slice"
import "core:os"
import "../shared"

Dir  :: enum { Up, Right, Down, Left }
Dirs :: bit_set[Dir]

Shape :: struct {
    tile: byte,
    dirs: Dirs,
    cost: int,
}

SHAPES := [?]Shape{
    {'|', {.Up, .Down},    2},
    {'-', {.Left, .Right}, 3},
    {'F', {.Down, .Right}, 5},
    {'7', {.Down, .Left},  7},
    {'L', {.Up, .Right},   11},
    {'J', {.Up, .Left},    13},
}
OFFSETS  := [Dir][2]int{ .Up = {-1, 0}, .Right = {0, 1}, .Down = {1, 0}, .Left = {0, -1} }
OPPOSITE := [Dir]Dir{ .Up = .Down, .Right = .Left, .Down = .Up, .Left = .Right }

main :: proc() {
    context.allocator = shared.track_leaks()

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)

    w := 0
    for b in data {
        if b == '\n' || b == '\r' do continue
        data[w] = b
        w += 1
    }
    board := data[:w] // flat n*n grid
    n := int(math.sqrt(f64(w)))

    changed := true
    for changed {
        changed = false
        for x in 0..<n {
            for y in 0..<n {
                changed = place(board, n, x, y) || changed
            }
        }
    }

    time_cost := 0
    for x in 0..<n {
        for y in 0..<n {
            tile, _ := get(board, n, x, y)
            if shape, ok := shape_of(tile); ok {
                time_cost += shape.cost * (1 + x + 1000*y)
            }
        }
    }
    fmt.println(time_cost)

    // part 1's deductions are forced, so part 2 can start from that board
    fmt.println(solve_loop(board, n))
}

// ---------------- part 2 ----------------

// Candidate shapes for a cell, as indices into SHAPES
Cands :: bit_set[0..<6; u8]
ALL_SHAPES :: Cands{0, 1, 2, 3, 4, 5}

solve_loop :: proc(board: []byte, n: int) -> int {
    dom := make([]Cands, n*n)
    defer delete(dom)

    traces := 0
    for b, i in board {
        switch b {
        case '#': // stays {}
        case '.': dom[i] = ALL_SHAPES; traces += 1
        case:
            for s, si in SHAPES do if s.tile == b do dom[i] = {si}
            traces += 1
        }
    }

    everything := make([]int, n*n)
    defer delete(everything)
    for &v, i in everything do v = i

    if !propagate(dom, board, n, everything) || !search(dom, board, n, traces) {
        fmt.println("no solution")
        return 0
    }

    total := 0
    for c, i in dom {
        for s in c do total += SHAPES[s].cost * (1 + i/n + 1000*(i%n))
    }
    return total
}

neighbour :: proc(n, p: int, d: Dir) -> (int, bool) {
    x := p/n + OFFSETS[d].x
    y := p%n + OFFSETS[d].y
    if x < 0 || x >= n || y < 0 || y >= n do return -1, false
    return x*n + y, true
}

// Does any candidate in c connect towards d? Does any not?
sides :: proc(c: Cands, d: Dir) -> (some_yes, some_no: bool) {
    for s in c {
        if d in SHAPES[s].dirs do some_yes = true
        else do some_no = true
    }
    return
}

// Drop every candidate that no neighbour option agrees with, until nothing changes.
// Returns false if some cell runs out of candidates (contradiction).
propagate :: proc(dom: []Cands, board: []byte, n: int, start: []int) -> bool {
    queue := make([dynamic]int)
    defer delete(queue)
    append(&queue, ..start)

    for len(queue) > 0 {
        p := pop(&queue)
        if board[p] == '#' do continue

        cur := dom[p]
        next: Cands
        for s in cur {
            ok := true
            for d in Dir {
                conn := d in SHAPES[s].dirs
                q, inside := neighbour(n, p, d)
                if !inside || board[q] == '#' {
                    if conn { ok = false; break }
                    continue
                }
                yes, no := sides(dom[q], OPPOSITE[d])
                if (conn && !yes) || (!conn && !no) { ok = false; break }
            }
            if ok do next += {s}
        }

        if next == {} do return false
        if next != cur {
            dom[p] = next
            for d in Dir {
                if q, inside := neighbour(n, p, d); inside && board[q] != '#' do append(&queue, q)
            }
        }
    }
    return true
}

only :: proc(c: Cands) -> int {
    for s in c do return s
    return -1
}

// Every closed circuit made of decided cells must contain all traces.
loop_ok :: proc(dom: []Cands, board: []byte, n, traces: int) -> bool {
    seen := make([]bool, n*n)
    defer delete(seen)
    stack := make([dynamic]int)
    defer delete(stack)

    for c, p in dom {
        if seen[p] || card(c) != 1 do continue

        closed := true
        size := 0
        seen[p] = true
        append(&stack, p)
        for len(stack) > 0 {
            a := pop(&stack)
            size += 1
            for d in SHAPES[only(dom[a])].dirs {
                q, _ := neighbour(n, a, d) // propagation guarantees it's inside
                if card(dom[q]) != 1 {
                    closed = false
                } else if !seen[q] {
                    seen[q] = true
                    append(&stack, q)
                }
            }
        }
        if closed && size != traces do return false
    }
    return true
}

// Guess the most constrained cell, propagate, recurse; undo on contradiction.
// On success the solution is written into dom.
search :: proc(dom: []Cands, board: []byte, n, traces: int) -> bool {
    if !loop_ok(dom, board, n, traces) do return false

    pick, best := -1, 7
    for c, p in dom {
        k := card(c)
        if k > 1 && k < best {
            pick, best = p, k
            if k == 2 do break
        }
    }
    if pick < 0 do return true // everything decided

    for s in dom[pick] {
        child := slice.clone(dom)
        defer delete(child)

        child[pick] = {s}

        // start from the neighbours: pick itself won't shrink, so it wouldn't wake them up
        around: [4]int
        count := 0
        for d in Dir {
            if q, inside := neighbour(n, pick, d); inside && board[q] != '#' {
                around[count] = q
                count += 1
            }
        }

        if propagate(child, board, n, around[:count]) && search(child, board, n, traces) {
            copy(dom, child)
            return true
        }
    }
    return false
}

get :: proc(board: []byte, n, x, y: int) -> (byte, bool) {
    if !(x >= 0 && x < n) do return 0, false
    if !(y >= 0 && y < n) do return 0, false

    return board[n*x+y], true
}

put :: proc(board: []byte, n, x, y: int, b: byte) {
    board[n*x+y] = b
}

shape_of :: proc(b: byte) -> (Shape, bool) {
    for s in SHAPES do if s.tile == b do return s, true
    return {}, false // '#' or '.'
}

place :: proc(board: []byte, n, x, y: int) -> bool {
    if b, ok := get(board, n, x, y); !ok || b != '.' do return false

    must, cant: Dirs
    for d in Dir {
        nb, ok := get(board, n, x + OFFSETS[d].x, y + OFFSETS[d].y)
        if !ok || nb == '#' {
            cant += {d}
        } else if nb == '.' {
            // unknown, no constraint yet
        } else if shape, _ := shape_of(nb); OPPOSITE[d] in shape.dirs {
            must += {d}
        } else {
            cant += {d}
        }
    }

    found: byte
    count := 0
    for s in SHAPES {
        if must <= s.dirs && (s.dirs & cant) == {} {
            found = s.tile
            count += 1
        }
    }
    if count != 1 do return false

    put(board, n, x, y, found)
    return true
}

print_board :: proc(board: []byte, n: int) {
    for x in 0..<n {
        for y in 0..<n {
            elem, _ := get(board, n, x, y)
            fmt.print(rune(elem))
        }
        fmt.println()
    }
    fmt.println()
}
