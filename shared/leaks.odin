package shared

import "core:fmt"
import "core:mem"

// Put this as the first line of main:
//
//     context.allocator = shared.track_leaks()
//
// In -debug builds every allocation made through context.allocator is tracked,
// and a report of leaks and bad frees is printed when the calling scope ends
// (via deferred_out, so it runs after all of main's own defers).
// In non-debug builds it does nothing and returns the allocator unchanged.
@(deferred_out = report_leaks)
track_leaks :: proc() -> mem.Allocator {
	when ODIN_DEBUG {
		track := new(mem.Tracking_Allocator)
		mem.tracking_allocator_init(track, context.allocator)
		return mem.tracking_allocator(track)
	} else {
		return context.allocator
	}
}

report_leaks :: proc(allocator: mem.Allocator) {
	when ODIN_DEBUG {
		track := (^mem.Tracking_Allocator)(allocator.data)

		if len(track.allocation_map) > 0 {
			fmt.eprintfln("=== %v allocations not freed ===", len(track.allocation_map))
			for _, entry in track.allocation_map {
				fmt.eprintfln("- %v bytes @ %v", entry.size, entry.location)
			}
		}
		if len(track.bad_free_array) > 0 {
			fmt.eprintfln("=== %v bad frees ===", len(track.bad_free_array))
			for entry in track.bad_free_array {
				fmt.eprintfln("- %p @ %v", entry.memory, entry.location)
			}
		}
		if len(track.allocation_map) == 0 && len(track.bad_free_array) == 0 {
			fmt.eprintln("=== no leaks ===")
		}

		backing := track.backing
		mem.tracking_allocator_destroy(track)
		free(track, backing)
	}
}
