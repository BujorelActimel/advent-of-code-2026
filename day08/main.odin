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
}

expand_pass :: proc(pass_buff: []byte, target_len: int, curr_len: int, step := 1) {
    if curr_len >= target_len do return

    piece := strings.reverse(string(pass_buff[step-1:2*step-1]))
    defer delete(piece)
    
    n := copy(pass_buff[curr_len:], piece)
    expand_pass(pass_buff, target_len, curr_len+n, step+1)
}
