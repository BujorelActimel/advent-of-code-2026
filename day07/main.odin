package main

import "core:fmt"
import "core:strconv"
import "core:strings"
import "core:os"
import "../shared"

Location :: struct {
    x: int,
    y: int,
    distance: Distance,
    between: [2]string,
    type: Location_Type,
}

Distance :: struct {
    x: int,
    y: int,
    location_name: string,
}

Location_Type :: enum {
    Exact,
    Composed,
    Between,
}

main :: proc() {
    defer free_all(context.temp_allocator)
    context.allocator = shared.track_leaks()

    locations := make(map[string]Location)
    defer delete(locations)

    data, _ := os.read_entire_file_from_path("input.txt", context.allocator)
    defer delete(data)

    lines := strings.split_lines(string(data))
    defer delete(lines)

    for line in lines {
        if strings.contains(line, "is at") {
            res, _ := strings.split(line, " is at ")
            defer delete(res)
            loc := res[0]
            coord := strings.split(res[1], ",")
            defer delete(coord)
            x, _ := strconv.parse_int(coord[0])
            y, _ := strconv.parse_int(coord[1])

            locations[loc] = {x, y, {}, {}, .Exact}
        }
        else if strings.contains(line, "from") {
            res, _ := strings.split(line, " is ")
            defer delete(res)
            loc := res[0]

            res2, _ := strings.split(res[1], " from ")
            defer delete(res2)
            from := res2[1]

            coord := strings.split(res2[0], ",")
            defer delete(coord)
            x, _ := strconv.parse_int(coord[0])
            y, _ := strconv.parse_int(coord[1]) 

            locations[loc] = {0, 0, {x, y, from}, {}, .Composed}
        }
        else {
            res, _ := strings.split(line, " is between ")
            defer delete(res)
            loc := res[0]

            res2, _ := strings.split(res[1], " and ")
            defer delete(res2)
            b1, b2 := res2[0], res2[1]

            locations[loc] = {0, 0, {}, {b1, b2}, .Between}
        }
    }

    result := resolve(&locations, "SHOVEL")
    fmt.println(result.x, result.y, sep = ",")
}

resolve :: proc(locations: ^map[string]Location, target: string) -> Location {
    loc, ok := &locations[target]
    if !ok do return {}

    if loc.type == .Composed {
        // fmt.printfln("%s is %d,%d from %s", target, loc.distance.x, loc.distance.y, loc.distance.location_name)

        other_location := resolve(locations, loc.distance.location_name)
        loc.x = other_location.x + loc.distance.x
        loc.y = other_location.y + loc.distance.y
    }
    else if loc.type == .Between {
        // fmt.printfln("%s is between %s,%s", target, loc.between[0], loc.between[1])

        loc_a := resolve(locations, loc.between[0])
        loc_b := resolve(locations, loc.between[1])
        
        loc.x = (loc_a.x + loc_b.x) / 2
        loc.y = (loc_a.y + loc_b.y) / 2
    }
    else {
        // fmt.printfln("%s is at %d,%d", target, loc.x, loc.y)
    }

    loc.type = .Exact
    return loc^
}
