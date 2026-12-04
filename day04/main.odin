package main

import "core:slice"
import "core:fmt"
import "core:strings"
import "core:os"
import "../shared"

main :: proc() {
    defer free_all(context.temp_allocator)
    context.allocator = shared.track_leaks()

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    str_data, _ := strings.clone_from_bytes(data)
    defer delete(str_data)
    it := str_data
    delete(data)
    
    // part 1 - multiple small barcodes

    total := 0
    lines := make_dynamic_array([dynamic]string)
    defer delete(lines)

    for line in strings.split_lines_iterator(&it) {
        append(&lines, line)
        total += minimal_seq_size(line)
    }

    fmt.println(total)

    // part 2 - one long barcode

    barcode, _ := strings.join(lines[:], "")
    defer delete(barcode)
    fmt.println(minimal_seq_size(barcode))
}

minimal_seq_size :: proc(line: string) -> int {
    min_size := max(1, distinct_chars(line))
    for size in min_size..=len(line) {
        if check_seq(line, size) {
            return size
        }
    }
    return len(line)
}

check_seq :: proc(line: string, size: int) -> bool {
    n := len(line)
    seq := slice.clone(transmute([]byte)line[0:size], context.temp_allocator)

    for start := 0; start < n; start += size {
        // fmt.printfln("checking %s with %s", seq, line[start:start+min(size, n-start)])
        cur_seq := line[start:start+min(size, n-start)]
        for i in 0..<len(cur_seq) {
            if cur_seq[i] == '?' do continue
            if seq[i] == '?' {
                if cur_seq[i] != '?' {
                    seq[i] = cur_seq[i]
                }
            }
            if seq[i] != cur_seq[i] {
                return false
            }
        }
    }

    return true
}

distinct_chars :: proc(line: string) -> int {
    chars := make_dynamic_array([dynamic]rune, context.temp_allocator)
    defer delete(chars)

    for ch in line {
        if ch != '?' && !slice.contains(chars[:], ch) {
            append(&chars, ch)
        }
    }

    return len(chars)
}
