package main

import "core:math"
import "core:container/queue"
import "core:strconv"
import "core:fmt"
import "core:text/regex"
import "core:strings"
import "core:os"
import "core:slice"
import "../shared"

EXAMPLE :: #config(EXAMPLE, false)

when EXAMPLE {
    INPUT   :: "example.txt"
    TARGETS :: [3][2]int{{11, 20}, {10, 22}, {12, 20}}
    QUERY   :: 7
} else {
    INPUT   :: "input.txt"
    TARGETS :: [3][2]int{{47, 30}, {29, 59}, {56, 35}}
    QUERY   :: 2026
}

main :: proc() {
    defer free_all(context.temp_allocator)
    context.allocator = shared.track_leaks()

    lights := make(map[int][dynamic]int)
    defer {
        for _, arr in lights do delete(arr)
        delete(lights)
    }

    data, _ := os.read_entire_file_from_path(INPUT, context.allocator)
    defer delete(data)
    str_data := string(data)

    re, _ := regex.create(`^(\d+)-(\d+(?:,\d+)*)$`)
    defer regex.destroy_regex(re)
    
    for line in strings.split_lines_iterator(&str_data) {
        capture, _ := regex.match_and_allocate_capture(re, line)
        
        from, _ := strconv.parse_int(capture.groups[1])
        to, _ := strings.split(capture.groups[2], ",")

        for num in to {
            num_int, _ := strconv.parse_int(num)

            if from not_in lights    do lights[from] = {}
            if num_int not_in lights do lights[num_int] = {}

            append_elem(&lights[from], num_int)
            append_elem(&lights[num_int], from)
        }
        delete(to)

        regex.destroy_capture(capture)
    }

    // find the corners (has 2 connections)
    corners: [4]int = {}
    idx := 0
    for light in lights {
        if len(lights[light]) == 2 {
            corners[idx] = light
            idx += 1
        }
    }

    side_len := int(math.sqrt(f64(len(lights))))
    side1 := shortest_path(corners[0], corners[1], lights)
    side2: []int
    defer delete(side1)
    defer delete(side2)

    if len(side1) != side_len {
        delete(side1)
        side1 = shortest_path(corners[0], corners[2], lights)
        side2 = shortest_path(corners[1], corners[3], lights)
    } else {
        side2 = shortest_path(corners[2], corners[3], lights)
    }

    // asumes side_len is odd
    middle1 := side1[side_len/2]
    middle2 := side2[side_len/2]

    middle_line := shortest_path(middle1, middle2, lights)
    middle := middle_line[side_len/2]
    delete(middle_line)

    fmt.println(middle)

    // part 2 - give every light a (row, col), starting from a known edge.
    // side1 runs between two adjacent corners, so it is a whole edge: row 0.
    // Every light in row r has exactly one neighbour not placed yet (the one
    // below it), since the one above is in row r-1 and its left and right
    // neighbours are in row r. That neighbour is row r+1 at the same column.
    pos := make(map[int][2]int)
    defer delete(pos)

    prev_row := make([]int, side_len)
    curr_row := make([]int, side_len)
    defer delete(prev_row)
    defer delete(curr_row)

    for c in 0..<side_len {
        prev_row[c] = side1[c]
        pos[side1[c]] = {0, c}
    }
    for r in 1..<side_len {
        for c in 0..<side_len {
            id := unplaced_neighbour(prev_row[c], lights, pos)
            curr_row[c] = id
            pos[id] = {r, c}
        }
        prev_row, curr_row = curr_row, prev_row
    }

    // Find the rotation/flip that maps lights 1, 2, 3 onto their targets.
    // Comparing the steps 1->2 and 1->3 ignores the shift.
    p1 := pos[1]
    v12, v13 := pos[2] - p1, pos[3] - p1
    w12, w13 := TARGETS[1] - TARGETS[0], TARGETS[2] - TARGETS[0]

    found := false
    search: for swap in ([2]bool{false, true}) {
        for sx in ([2]int{1, -1}) {
            for sy in ([2]int{1, -1}) {
                if orient(v12, swap, sx, sy) == w12 && orient(v13, swap, sx, sy) == w13 {
                    answer := TARGETS[0] + orient(pos[QUERY] - p1, swap, sx, sy)
                    fmt.printfln("%v,%v", answer.x, answer.y)
                    found = true
                    break search
                }
            }
        }
    }
    if !found do fmt.eprintln("no rotation/flip matches the targets")
}


shortest_path :: proc(a, b: int, lights: map[int][dynamic]int) -> []int {
    q: queue.Queue(int)
    queue.init(&q)
    defer queue.destroy(&q)

    parents := make(map[int]int)
    defer delete(parents)

    parents[a] = a
    queue.push_back(&q, a)

    found := false
    for queue.len(q) > 0 {
        curr := queue.pop_front(&q)
        if curr == b {
            found = true
            break
        }
        for adj in lights[curr] {
            if adj not_in parents {
                parents[adj] = curr
                queue.push_back(&q, adj)
            }
        }
    }

    if !found {
        return nil
    }

    path: [dynamic]int
    for curr := b; ; curr = parents[curr] {
        append(&path, curr)
        if curr == a { break }
    }
    slice.reverse(path[:])

    return path[:]
}

unplaced_neighbour :: proc(id: int, lights: map[int][dynamic]int, pos: map[int][2]int) -> int {
    for adj in lights[id] {
        if adj not_in pos do return adj
    }
    panic("light has no unplaced neighbour")
}

// one of the 8 rotations/flips of the grid: optionally swap the axes, then
// optionally negate each one
orient :: proc(v: [2]int, swap: bool, sx, sy: int) -> [2]int {
    if swap do return {sx * v.y, sy * v.x}
    return {sx * v.x, sy * v.y}
}
