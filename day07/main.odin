package main

import "core:fmt"
import "core:math"
import "core:strconv"
import "core:strings"
import "core:os"
import "../shared"

Vec :: [2]int

Equation_Kind :: enum {
    At,      // a = d
    Offset,  // a = b + d
    Between, // 2a = b + c
}

Equation :: struct {
    kind: Equation_Kind,
    a, b, c: string,
    d: Vec,
}

main :: proc() {
    defer free_all(context.temp_allocator)
    context.allocator = shared.track_leaks()

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)

    lines := strings.split_lines(string(data))
    defer delete(lines)

    equations := make([dynamic]Equation)
    defer delete(equations)

    for line in lines {
        if line == "" do continue

        if strings.contains(line, " is at ") {
            res, _ := strings.split(line, " is at ")
            defer delete(res)
            append(&equations, Equation{kind = .At, a = res[0], d = parse_vec(res[1])})
        }
        else if strings.contains(line, " from ") {
            res, _ := strings.split(line, " is ")
            defer delete(res)
            res2, _ := strings.split(res[1], " from ")
            defer delete(res2)
            append(&equations, Equation{kind = .Offset, a = res[0], b = res2[1], d = parse_vec(res2[0])})
        }
        else {
            res, _ := strings.split(line, " is between ")
            defer delete(res)
            res2, _ := strings.split(res[1], " and ")
            defer delete(res2)
            append(&equations, Equation{kind = .Between, a = res[0], b = res2[0], c = res2[1]})
        }
    }

    known := make(map[string]Vec)
    defer delete(known)

    // basically constant propagation
    changed := true
    for changed {
        changed = false
        for e in equations {
            switch e.kind {
            case .At:
                if e.a not_in known {
                    known[e.a] = e.d
                    changed = true
                }
            case .Offset:
                pa, ka := known[e.a]
                pb, kb := known[e.b]
                if ka && !kb {
                    known[e.b] = pa - e.d
                    changed = true
                } else if kb && !ka {
                    known[e.a] = pb + e.d
                    changed = true
                }
            case .Between:
                pa, ka := known[e.a]
                pb, kb := known[e.b]
                pc, kc := known[e.c]
                if !ka && kb && kc {
                    known[e.a] = (pb + pc) / 2
                    changed = true
                } else if ka && !kb && kc {
                    known[e.b] = 2 * pa - pc
                    changed = true
                } else if ka && kb && !kc {
                    known[e.c] = 2 * pa - pb
                    changed = true
                }
            }
        }
    }

    solve_linear(&known, equations[:])

    print_location(known, "SHOVEL")
    print_location(known, "X")
}

// Calcul Numeric for the win: propagation gets stuck when every remaining equation
// has 2+ unknowns, so solve what's left as a linear system (Gauss-Jordan)
solve_linear :: proc(known: ^map[string]Vec, equations: []Equation) {
    EPS :: 1e-9
    Term :: struct { name: string, coef: f64 }

    col_of := make(map[string]int)
    defer delete(col_of)
    names := make([dynamic]string)
    defer delete(names)

    for e in equations {
        for name in ([3]string{e.a, e.b, e.c}) {
            if name != "" && name not_in known^ && name not_in col_of {
                col_of[name] = len(names)
                append(&names, name)
            }
        }
    }

    n := len(names)
    if n == 0 do return
    w := n + 2 // n coefficients, then rhs x, rhs y

    rows := make([dynamic][]f64)
    defer {
        for row in rows do delete(row)
        delete(rows)
    }

    for e in equations {
        terms: [3]Term
        count: int
        rhs: Vec
        switch e.kind {
        case .At:      terms = {{e.a, 1}, {}, {}};          count = 1; rhs = e.d
        case .Offset:  terms = {{e.a, 1}, {e.b, -1}, {}};   count = 2; rhs = e.d // a - b = d
        case .Between: terms = {{e.a, 2}, {e.b, -1}, {e.c, -1}}; count = 3     // 2a - b - c = 0
        }

        row := make([]f64, w)
        rx, ry := f64(rhs.x), f64(rhs.y)
        has_unknown := false
        for t in terms[:count] {
            if col, ok := col_of[t.name]; ok {
                row[col] += t.coef
                has_unknown = true
            } else {
                v := known[t.name]
                rx -= t.coef * f64(v.x)
                ry -= t.coef * f64(v.y)
            }
        }
        if !has_unknown {
            delete(row)
            continue
        }
        row[n], row[n + 1] = rx, ry
        append(&rows, row)
    }

    pivot_row := make([]int, n)
    defer delete(pivot_row)
    for &p in pivot_row do p = -1

    r := 0
    for col in 0 ..< n {
        if r == len(rows) do break

        best := r
        for i in r + 1 ..< len(rows) {
            if abs(rows[i][col]) > abs(rows[best][col]) do best = i
        }
        if abs(rows[best][col]) < EPS do continue // free variable

        rows[r], rows[best] = rows[best], rows[r]
        p := rows[r][col]
        for j in 0 ..< w do rows[r][j] /= p

        for i in 0 ..< len(rows) {
            if i == r do continue
            f := rows[i][col]
            if f == 0 do continue
            for j in 0 ..< w do rows[i][j] -= f * rows[r][j]
        }

        pivot_row[col] = r
        r += 1
    }

    // A pivot variable is determined only if its row doesn't depend on any free variable.
    for col in 0 ..< n {
        pr := pivot_row[col]
        if pr < 0 do continue
        row := rows[pr]
        determined := true
        for j in 0 ..< n {
            if j != col && abs(row[j]) > EPS {
                determined = false
                break
            }
        }
        if determined {
            known[names[col]] = {int(math.round(row[n])), int(math.round(row[n + 1]))}
        }
    }
}

parse_vec :: proc(s: string) -> Vec {
    coord := strings.split(s, ",")
    defer delete(coord)
    x, _ := strconv.parse_int(coord[0])
    y, _ := strconv.parse_int(coord[1])
    return {x, y}
}

print_location :: proc(known: map[string]Vec, name: string) {
    if p, ok := known[name]; ok {
        fmt.printfln("%s: %d,%d", name, p.x, p.y)
    } else {
        fmt.printfln("%s: unresolved", name)
    }
}
