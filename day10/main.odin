package main

import pq "core:container/priority_queue"
import "core:fmt"
import "core:math/bits"
import "core:os"
import "core:strings"
import "../shared"

INF :: max(int) / 4

OFFSETS := [4][2]int{{-1, 0}, {0, 1}, {1, 0}, {0, -1}}

main :: proc() {
    context.allocator = shared.track_leaks()

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)

    text := string(data)
    rows := make([dynamic]string)
    defer delete(rows)

    part1, part2 := 1, 1
    for line in strings.split_lines_iterator(&text) {
        l := strings.trim_right(line, "\r")
        if len(l) == 0 {
            if len(rows) > 0 {
                p1, p2 := solve_region(rows[:])
                part1 *= p1
                part2 *= p2
                clear(&rows)
            }
            continue
        }
        append(&rows, l)
    }
    if len(rows) > 0 {
        p1, p2 := solve_region(rows[:])
        part1 *= p1
        part2 *= p2
    }

    fmt.println("part 1:", part1)
    fmt.println("part 2:", part2)
}

solve_region :: proc(rows: []string) -> (part1, part2: int) {
    h, w := len(rows), len(rows[0])

    robots := make([dynamic]int)
    shelters := make([dynamic]int)
    defer delete(robots)
    defer delete(shelters)

    for r in 0..<h {
        for c in 0..<len(rows[r]) {
            switch rows[r][c] {
            case '@': append(&robots, r*w + c)
            case 'S': append(&shelters, r*w + c)
            }
        }
    }
    n := len(robots)
    assert(n == len(shelters), "robot/shelter count mismatch")

    cost := make([]int, n*n)
    defer delete(cost)

    dist := make([]int, h*w)
    defer delete(dist)
    queue := make([dynamic]int)
    defer delete(queue)

    for start, i in robots {
        bfs(rows, w, []int{start}, dist, &queue)
        for s, j in shelters do cost[i*n + j] = dist[s]
    }

    full := (1 << uint(n)) - 1
    dp := make([]int, full + 1)
    defer delete(dp)
    for &v in dp do v = INF
    dp[0] = 0

    for mask in 0..<full {
        if dp[mask] == INF do continue
        i := int(bits.count_ones(uint(mask)))
        for j in 0..<n {
            bit := 1 << uint(j)
            if mask & bit != 0 || cost[i*n + j] == INF do continue
            next := mask | bit
            dp[next] = min(dp[next], dp[mask] + cost[i*n + j])
        }
    }

    assert(dp[full] != INF, "no valid assignment")
    
    bfs(rows, w, shelters[:], dist, &queue)
    return dp[full], solve_broadcast(rows, robots[:], dist)
}


MAX_ROBOTS :: 16
State :: [MAX_ROBOTS]u16

Node :: struct {
    f, g: int, // f = g + heuristic
    s:    State,
}

solve_broadcast :: proc(rows: []string, robots: []int, dist: []int) -> int {
    w := len(rows[0])
    n := len(robots)
    assert(n <= MAX_ROBOTS, "too many robots for State")

    start: State
    for p, i in robots do start[i] = u16(p)

    best := make(map[State]int)
    defer delete(best)

    q: pq.Priority_Queue(Node)
    pq.init(&q, node_less, pq.default_swap_proc(Node))
    defer pq.destroy(&q)

    best[start] = 0
    pq.push(&q, Node{heuristic(start, n, dist), 0, start})

    for pq.len(q) > 0 {
        cur := pq.pop(&q)
        if cur.g > best[cur.s] do continue // stale entry
        if cur.f == cur.g do return cur.g   // heuristic 0 => everyone in a shelter

        for off in OFFSETS {
            next := step(rows, w, cur.s, n, off)
            g := cur.g + 1
            if old, ok := best[next]; ok && old <= g do continue
            best[next] = g
            pq.push(&q, Node{g + heuristic(next, n, dist), g, next})
        }
    }

    assert(false, "no broadcast solution")
    return INF
}

node_less :: proc(a, b: Node) -> bool {
    return a.f < b.f || (a.f == b.f && a.g > b.g)
}

heuristic :: proc(s: State, n: int, dist: []int) -> int {
    m := 0
    for i in 0..<n do m = max(m, dist[int(s[i])])
    return m
}

step :: proc(rows: []string, w: int, s: State, n: int, off: [2]int) -> (next: State) {
    for i in 0..<n {
        p := int(s[i])
        r, c := p / w, p % w
        nr, nc := r + off[0], c + off[1]
        if nr >= 0 && nr < len(rows) && nc >= 0 && nc < len(rows[nr]) && rows[nr][nc] != '#' {
            next[i] = u16(nr*w + nc)
        } else {
            next[i] = s[i]
        }
    }
    return
}

bfs :: proc(rows: []string, w: int, sources: []int, dist: []int, queue: ^[dynamic]int) {
    for &d in dist do d = INF
    clear(queue)

    for s in sources {
        dist[s] = 0
        append(queue, s)
    }
    for head := 0; head < len(queue); head += 1 {
        cur := queue[head]
        r, c := cur / w, cur % w
        for off in OFFSETS {
            nr, nc := r + off[0], c + off[1]
            if nr < 0 || nr >= len(rows) || nc < 0 || nc >= len(rows[nr]) do continue
            if rows[nr][nc] == '#' do continue
            next := nr*w + nc
            if dist[next] != INF do continue
            dist[next] = dist[cur] + 1
            append(queue, next)
        }
    }
}
