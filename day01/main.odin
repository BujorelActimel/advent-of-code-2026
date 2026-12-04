package main

import "core:slice"
import "core:strconv"
import "core:strings"
import "core:os"
import "core:fmt"
import "../shared"

Entry :: struct {
    key: int,
    val: int,
}

main :: proc() {
    context.allocator = shared.track_leaks()

    bytes, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    data := strings.clone_from_bytes(bytes)
    delete(bytes)
    res, _ := strings.split(data, "\n")
    delete(data)
    defer delete(res)

    freq: map[int]int
    defer delete(freq)

    for num in res {
        num_int, _ := strconv.parse_int(num, 10)
        freq[num_int] += 1
    }

    keys, _ := slice.map_keys(freq)
    defer delete(keys)
    vals, _ := slice.map_values(freq)
    defer delete(vals)
    n := len(keys)
    
    entries := make_dynamic_array([dynamic]Entry)
    defer delete(entries)
    for i in 0..<len(keys) {
        append_elem(&entries, Entry{keys[i], vals[i]})
    }
    
    slice.sort_by(entries[:], proc(a, b: Entry) -> bool {
        return a.val > b.val
    })

    result_part_1 := entries[0].key * entries[1].key * entries[2].key
    fmt.println(result_part_1)

    result_part_2 := entries[n-1].key * entries[n-2].key * entries[n-3].key
    fmt.println(result_part_2)
}
