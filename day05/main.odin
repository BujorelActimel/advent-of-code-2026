package main

import "core:slice"
import "core:text/regex"
import "core:math"
import "core:strconv"
import "core:fmt"
import "core:strings"
import "core:os"
import "../shared"

main :: proc() {
    defer free_all(context.temp_allocator)
    context.allocator = shared.track_leaks()

    // proc1()
    proc2()
}

proc1 :: proc() {
    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)
    buttons, _ := strings.split(string(data), " ")
    defer delete(buttons)

    nums: map[int]struct{}
    defer delete(nums)
    nums[0] = {}

    for press in 1..=3 {
        next: map[int]struct{}

        for num in nums {
            for button in buttons {
                next[appply(button, num)] = {}
            }
        }

        delete(nums)
        nums = next
    }

    keys, _ := slice.map_keys(nums)
    defer delete(keys)
    slice.sort(keys)

    sum := 0
    for num in keys {
        sum += num
    }
    fmt.println(sum)
}

proc2 :: proc() {
    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)
    buttons, _ := strings.split(string(data), " ")
    defer delete(buttons)

    nums: map[int]struct{}
    defer delete(nums)
    nums[0] = {}

    last_len := 0

    for last_len != len(nums) {
        last_len = len(nums)
        next: map[int]struct{}

        for num in nums {
            for button in buttons {
                new_val := appply(button, num)
                if int_len(new_val) > 4 {
                    continue
                }
                next[new_val] = {}
            }
        }

        delete(nums)
        nums = next
    }

    keys, _ := slice.map_keys(nums)
    defer delete(keys)
    slice.sort(keys)

    sum := 0
    for num in keys {
        sum += num
    }
    fmt.println(sum)
}

appply :: proc(button: string, display: int) -> int {
    n := len(button)
    inside := button[1:n-1]

    if "oct" == inside {
        return oct(display)
    }

    if "bksp" == inside {
        return display / 10
    }
    
    num, ok := strconv.parse_int(inside)
    if !ok {
        if inside[0] == '*' {
            num, _ = strconv.parse_int(inside[1:])
            return num * display
        }
        else if inside[0] == '/' {
            num, _ = strconv.parse_int(inside[1:])
            return display / num
        }
        else {
            re, _ := regex.create(`(\d+)->(\d+)`)
            defer regex.destroy(re)
            capture, _ := regex.match(re, inside)
            // fmt.println(inside)
            defer regex.destroy(capture)

            // fmt.printfln("display: %d, from: %s, to: %s", display, capture.groups[1], capture.groups[2])
            
            return int_replace(display, capture.groups[1], capture.groups[2])
        }
    }
    else {
        return display * int(math.pow(f16(10), f16(int_len(num)))) + num
    }
    return -1
}

int_len :: proc(num: int) -> int {
    num := num
    length := 0
    for num > 0 {
        length += 1
        num /= 10
    }
    return length
}

int_replace :: proc(num: int, from: string, to: string) -> int {
    free_all(context.temp_allocator)
    num_str := int_to_string(num)
    defer delete(num_str)
    new, _ := strings.replace_all(num_str, from, to, context.temp_allocator)
    res, _ := strconv.parse_int(new)
    return res
}

int_to_string :: proc(num: int) -> string {
    sb: strings.Builder 
    strings.builder_init(&sb)
    defer strings.builder_destroy(&sb)
    strings.write_int(&sb, num)

    return strings.clone(strings.to_string(sb))
}

oct :: proc(num: int) -> int {
    num := num
    result := 0
    place := 1
    for num > 0 {
        result += (num % 8) * place
        place *= 10
        num /= 8
    }
    return result
}
