package main

import "core:fmt"
import "core:os"

main :: proc() {
    data, _ := os.read_entire_file_from_path("example.txt", context.allocator)

    total := 0
    curr := 1

    for color in data {
        num := color_to_num(color)

        if num == curr {
            total += 6
            continue
        }

        distance := num - curr
        if distance < 0 {
            distance += 6
        }

        // fmt.printfln("From %d to %d distance %d, total=%d", curr, num, distance, total)

        curr = num
        total += distance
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
