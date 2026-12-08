package main

import "core:strconv"
import "core:strings"
import "core:fmt"
import "core:os"
import "../shared"

main :: proc() {
    context.allocator = shared.track_leaks()

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)

    lines := strings.split_lines(string(data))
    defer delete(lines)

    seed := strings.trim_prefix(lines[0], "Seed: ")
    pass_start, _ := strconv.parse_int(strings.trim_prefix(lines[1], "Password start: "))
    pass_start -= 1
    pass_len, _ := strconv.parse_int(strings.trim_prefix(lines[2], "Password length: "))

    target_len := pass_start+pass_len
    pass_buff := make([]byte, target_len)
    defer delete(pass_buff)
    n := copy(pass_buff, seed)

    expand_pass(pass_buff[:], target_len, n)
    
    fmt.println(string(pass_buff[pass_start:pass_start+pass_len]))

    part2 := make([]byte, pass_len)
    defer delete(part2)
    for i in 0 ..< pass_len {
        part2[i] = letter_at(seed, pass_start + 100000000000000 + i)
    }
    fmt.println(string(part2))
}

letter_at :: proc(seed: string, pos: int) -> byte {
    pos := pos
    for pos >= len(seed) {
        // Find the step s whose block [start, start+s) contains pos
        start, s := len(seed), 1
        for start + s <= pos {
            start += s
            s += 1
        }
        // Step s copied positions s-1 .. 2s-2 in reverse.
        pos = 2*s - 2 - (pos - start)
    }
    return seed[pos]
}

expand_pass :: proc(pass_buff: []byte, target_len: int, curr_len: int, step := 1) {
    if curr_len >= target_len do return

    piece := strings.reverse(string(pass_buff[step-1:2*step-1]))
    defer delete(piece)
    
    n := copy(pass_buff[curr_len:], piece)
    expand_pass(pass_buff, target_len, curr_len+n, step+1)
}
