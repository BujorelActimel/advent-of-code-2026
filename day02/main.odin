package main

import "core:slice"
import "core:fmt"
import "core:os"

main :: proc() {
    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)

    total := 0
    curr := 1

    freq := make_map(map[int]int)

    for color in data {
        num := color_to_num(color)
        freq[num] += 1

        dist := compute_dist(curr, num)
        curr = num
        total += dist
    }

    fmt.println(total)

    // part 2 - maximum possible distance
    curr = 1
    total = 0

    keys, _ := slice.map_keys(freq);

    for  !slice.is_empty(keys) {
        // fmt.println("[MAP]:", keys)
        
        new, amount, dist := find_furthest_color(curr, freq)
        if new == curr {
            total += dist*amount
        }
        else {
            total += dist
            total += 6 * (amount-1)
        }

        // fmt.printfln("[MAIN-LOOP]: curr = %d, new = %d, amount = %d, dist = %d, total = %d", curr, new, amount, dist, total)

        curr = new
        delete_key(&freq, new)
        keys, _ = slice.map_keys(freq);
    }

    fmt.println(total)
}

color_to_num :: proc(color: byte) -> int {
    switch color {
        case 'r': return 1
        case 'o': return 2
        case 'y': return 3
        case 'g': return 4
        case 'b': return 5
        case 'v': return 6
    }
    return 0
}

compute_dist :: proc(color_a: int, color_b: int) -> int {
    if color_a == color_b do return 6
    dist := color_b - color_a
    if dist < 0 do return dist + 6
    return dist
}

find_furthest_color :: proc(curr: int, freq: map[int]int) -> (color_num: int, amount: int, distance: int) {
    // fmt.println("[SORT]:", freq)
    distance = 0
    for color in freq {
        dist := compute_dist(curr, color)
        if dist > distance {
            color_num = color
            amount = freq[color]
            distance = dist
        }
    }
    // fmt.printfln("[SORT]: Fount the furthest point: code=%d, amount=%d, dist=%d", color_num, amount, distance)
    return
}
