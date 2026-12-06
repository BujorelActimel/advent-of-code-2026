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

main :: proc() {
    defer free_all(context.temp_allocator)
    context.allocator = shared.track_leaks()

    lights := make(map[int][dynamic]int)
    defer {
        for _, arr in lights do delete(arr)
        delete(lights)
    }

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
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

    side_len := int(math.sqrt(f16(len(lights))))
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