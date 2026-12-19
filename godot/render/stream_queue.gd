class_name StreamQueue
extends RefCounted
## Görev 17 (devam): frame-budgeted render streaming queue (render only, main thread). Items are small Callables
## (one MultiMesh group, one chunk mesh, two splat window layers, freeing a region's nodes); pump() runs them in
## order until the frame budget (data/port/render.json streamBudgetMs) is spent: an item starts only while the
## elapsed time is below the budget and at least one item runs per call, so a pump lasts <= budget + one item.
## CPU preparation (decor transform buffers, splat layer images) runs on the WorkerThreadPool (run_async); its
## result enters the queue as an "apply" item when the task has finished (collected at the start of each pump).
## Urgent items (terrain chunk uploads) run before the normal ones. Stale work (a region cell that left and came
## back, a window that moved again) is skipped by the items themselves through version counters. drain() runs
## everything (waiting for the tasks): setup / loading screen, no budget.

var budget_usec: int = 4000
var _urgent: Array[Callable] = []
var _items: Array[Callable] = []
## [task id, result box [Variant], then Callable] in submission order
var _tasks: Array[Array] = []
## Görev 20h: urgent tasks (splat window cells): high-priority pool tasks, collected as soon as each one finishes
## (no head-of-line wait behind decor / cover work); their "then" runs as an urgent item.
var _utasks: Array[Array] = []
## Stats (tests, logs): last pump duration, time elapsed when its last item started, worst item, totals.
var last_usec: int = 0
var last_start_usec: int = 0
var max_item_usec: int = 0
var max_pump_usec: int = 0
var steps: int = 0
var pumps: int = 0


func _init(p_budget_usec: int = 4000) -> void:
	budget_usec = p_budget_usec


## Budget from data/port/render.json streamBudgetMs (4 ms default).
static func budget_from_data() -> int:
	var cfg: Dictionary = Data.json("port/render")
	return roundi(float(cfg.get("streamBudgetMs", 4.0)) * 1000.0)


func push(c: Callable, urgent: bool = false) -> void:
	if urgent:
		_urgent.append(c)
	else:
		_items.append(c)


## work() runs on the WorkerThreadPool (no scene tree / RenderingServer); then(result) runs later as a queue item
## (urgent: a high-priority task whose then() runs before the normal items).
func run_async(work: Callable, then: Callable, urgent: bool = false) -> void:
	var box: Array = [null]
	var id: int = WorkerThreadPool.add_task(func() -> void: box[0] = work.call(), urgent, "render stream")
	if urgent:
		_utasks.append([id, box, then])
	else:
		_tasks.append([id, box, then])


func size() -> int:
	return _urgent.size() + _items.size() + _tasks.size() + _utasks.size()


func is_empty() -> bool:
	return size() == 0


func urgent_count() -> int:
	return _urgent.size()


## Run items for at most `budget` µs (< 0 = the queue's budget_usec); returns the items run.
func pump(budget: int = -1) -> int:
	var b: int = budget_usec if budget < 0 else budget
	var t0: int = Time.get_ticks_usec()
	_collect(false)
	FrameProf.lap("sq_collect", t0)
	var n: int = 0
	last_start_usec = 0
	while not _urgent.is_empty() or not _items.is_empty():
		var el: int = Time.get_ticks_usec() - t0
		if n > 0 and el >= b:
			break
		last_start_usec = el
		var c: Callable = _urgent.pop_front() if not _urgent.is_empty() else _items.pop_front()
		var s0: int = Time.get_ticks_usec()
		c.call()
		max_item_usec = maxi(max_item_usec, Time.get_ticks_usec() - s0)
		if FrameProf.on:
			FrameProf.lap("sq_" + str(c.get_method()), s0)
		n += 1
	steps += n
	pumps += 1
	last_usec = Time.get_ticks_usec() - t0
	max_pump_usec = maxi(max_pump_usec, last_usec)
	return n


## Run everything, waiting for the worker tasks (no budget).
func drain() -> void:
	while not is_empty():
		_collect(true)
		while not _urgent.is_empty() or not _items.is_empty():
			var c: Callable = _urgent.pop_front() if not _urgent.is_empty() else _items.pop_front()
			c.call()
			steps += 1


## Wait for the worker tasks and drop every pending item (exit).
func clear() -> void:
	for t: Array in _tasks + _utasks:
		WorkerThreadPool.wait_for_task_completion(int(t[0]))
	_tasks.clear()
	_utasks.clear()
	_urgent.clear()
	_items.clear()


## Finished tasks (in order; with wait every task) -> their "then" items.
func _collect(wait: bool) -> void:
	var i: int = 0
	while i < _utasks.size():
		var u: Array = _utasks[i]
		if not wait and not WorkerThreadPool.is_task_completed(int(u[0])):
			i += 1
			continue
		WorkerThreadPool.wait_for_task_completion(int(u[0]))
		_utasks.remove_at(i)
		var ub: Array = u[1]
		var ut: Callable = u[2]
		_urgent.append(func() -> void: ut.call(ub[0]))
	while not _tasks.is_empty():
		var t: Array = _tasks[0]
		var id: int = t[0]
		if not wait and not WorkerThreadPool.is_task_completed(id):
			return
		WorkerThreadPool.wait_for_task_completion(id)
		_tasks.pop_front()
		var box: Array = t[1]
		var then: Callable = t[2]
		_items.append(func() -> void: then.call(box[0]))
