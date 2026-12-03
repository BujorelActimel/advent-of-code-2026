package main

import "core:slice"
import "base:runtime"
import "core:fmt"
import "core:os"

Tree_Pos :: struct {
    line: int,
    col: int,
}

main :: proc() {
    forest := get_map(context.allocator)
    defer delete(forest)

    trees := make_dynamic_array([dynamic]Tree_Pos)
    defer delete(trees)

    for line, i in forest {
        for cell, j in line {
            if cell == '#' {
                append_elem(&trees, {i, j})
            }
        }
    }

    n := len(forest)

    // grid-aligned squares
    count := 0
    for tree in trees {
        max_possible_size := min(n - tree.col, n - tree.line)
        for size in 2..=max_possible_size {
            count += int(check_square(tree, forest, size))
        }
    }
    fmt.println(count)

    // also angled squares
    for tree in trees {
        for size in 2..=len(forest) {
            for angle in 1..=size-2 {
                count += int(check_square_angled(tree, forest, size, angle))
            }
        }
    }
    fmt.println(count)
}

check_square :: proc(tree: Tree_Pos, forest: [][]byte, size: int) -> bool {
    n := len(forest)
    padding := size-1

    if tree.col+padding >= n do return false
    if tree.line+padding >= n do return false

    return forest[tree.line][tree.col] == '#' &&
            forest[tree.line][tree.col+padding] == '#' &&
            forest[tree.line+padding][tree.col] == '#' &&
            forest[tree.line+padding][tree.col+padding] == '#'
}

/*
	a square has a, b, c, d, from left to right, up to down
    so a is the point passed as argument tree, and angle is 
    how many places to the right it has been moved
    based on that angle we can move the other points too
    b goes down that many places
    c goes left
    d goes up
*/
check_square_angled :: proc(tree: Tree_Pos, forest: [][]byte, size: int, angle: int) -> bool {
    n := len(forest)

    // validate b
    if tree.line + angle >= n do return false
    if tree.col + (size-1-angle) >= n do return false

    // validate c
    if tree.line + (size-1) >= n do return false
    if tree.col + (size-1-2*angle) >= n do return false
    if tree.col + (size-1-2*angle) < 0 do return false

    // validate d
    if tree.line + (size-1-angle) >= n do return false
    if tree.col - angle < 0 do return false

    return forest[tree.line][tree.col] == '#' && // a
            forest[tree.line+angle][tree.col + (size-1-angle)] == '#' && // b
            forest[tree.line + (size-1)][tree.col + (size-1-2*angle)] == '#' && // c
            forest[tree.line + (size-1-angle)][tree.col - angle] == '#' // d
}

get_map :: proc(allocator: runtime.Allocator) -> [][]byte {
    data, _ := os.read_entire_file_from_path("input.txt", allocator)
    defer delete(data)
    result := make_dynamic_array([dynamic][]byte, allocator)
    curr_line := make_dynamic_array([dynamic]byte, context.temp_allocator)
    defer delete(curr_line)
    for cell in data {
        if cell == '\n' {
            append_elem(&result, slice.clone(curr_line[:], allocator))
            clear(&curr_line)
        }
        else {
            append_elem(&curr_line, cell)
        }
    }
    if len(curr_line) > 0 {
        append(&result, slice.clone(curr_line[:], allocator))
    }
    return result[:]
}
