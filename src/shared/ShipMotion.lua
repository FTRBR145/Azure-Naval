-- One movement step, shared by the server and the owning client so prediction matches.
local ShipMotion = {}
local FLAT = Vector3.new(1, 0, 1)

function ShipMotion.Step(state, config, engine, move, targetYaw, dt, islands, bounds)
	local angle = targetYaw - state.Yaw
	state.Yaw += math.atan2(math.sin(angle), math.cos(angle)) * (1 - math.exp(-14 * dt))
	local facing = CFrame.Angles(0, state.Yaw, 0)
	local forward = if move.Y < 0 then config.ReverseSpeed else config.FullAheadSpeed
	local target = (facing.RightVector * move.X * config.HalfAheadSpeed + facing.LookVector * move.Y * forward) * engine
	local rate = if target.Magnitude < state.Velocity.Magnitude then config.Deceleration else config.Acceleration
	local velocity = state.Velocity:Lerp(target, 1 - math.exp(-rate * dt * 0.55))
	if velocity.Magnitude < 0.05 then velocity = Vector3.zero end
	state.Velocity = velocity
	state.Position += velocity * dt
	ShipMotion.Confine(state, config.CollisionRadius, islands, bounds)
end

-- Push out of shorelines and the arena edge, dropping the velocity heading into them.
function ShipMotion.Confine(state, radius, islands, bounds)
	local position, velocity = state.Position, state.Velocity
	for _, island in islands do
		local offset = (position - island.Position) * FLAT
		local limit = island.Radius + radius
		if offset.Magnitude < limit then
			local normal = if offset.Magnitude > 0.01 then offset.Unit else Vector3.zAxis
			position += normal * (limit - offset.Magnitude)
			velocity -= normal * math.min(velocity:Dot(normal), 0)
		end
	end
	local x, z = math.clamp(position.X, -bounds, bounds), math.clamp(position.Z, -bounds, bounds)
	if x ~= position.X then velocity *= Vector3.new(0, 0, 1) end
	if z ~= position.Z then velocity *= Vector3.new(1, 0, 0) end
	state.Position, state.Velocity = Vector3.new(x, 0, z), velocity
end

-- Keep `state` clear of another hull (capsule along its facing). Returns true on contact.
function ShipMotion.Separate(state, radius, otherPosition, otherYaw, otherSize, share)
	local reach = math.max((otherSize.Z - otherSize.X) / 2, 0)
	local hull = CFrame.new(otherPosition) * CFrame.Angles(0, otherYaw, 0)
	local along = math.clamp(hull:PointToObjectSpace(state.Position).Z, -reach, reach)
	local offset = (state.Position - hull * Vector3.new(0, 0, along)) * FLAT
	local limit = otherSize.X / 2 + radius
	if offset.Magnitude >= limit then return false end
	local normal = if offset.Magnitude > 0.01 then offset.Unit else hull.RightVector
	state.Position += normal * (limit - offset.Magnitude) * share
	state.Velocity -= normal * math.min(state.Velocity:Dot(normal), 0)
	return true
end

-- Fraction along a segment where it enters an oriented box, or nil.
function ShipMotion.SegmentBox(from, to, box, size)
	local a = box:PointToObjectSpace(from)
	local d = box:PointToObjectSpace(to) - a
	local half = size / 2
	local enter, exit = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local start, delta, limit = a[axis], d[axis], half[axis]
		if math.abs(delta) < 1e-6 then
			if math.abs(start) > limit then return nil end
		else
			local t1, t2 = (-limit - start) / delta, (limit - start) / delta
			enter = math.max(enter, math.min(t1, t2))
			exit = math.min(exit, math.max(t1, t2))
			if enter > exit then return nil end
		end
	end
	return enter
end

-- True when a straight line over the water crosses an island.
function ShipMotion.Blocked(from, to, islands)
	local path = (to - from) * FLAT
	local length = path.Magnitude
	if length < 1 then return false end
	for _, island in islands do
		local along = math.clamp((island.Position - from):Dot(path) / (length * length), 0, 1)
		if ((from + path * along - island.Position) * FLAT).Magnitude < island.Radius * 0.8 then return true end
	end
	return false
end

-- Where to aim so a shell meets a target moving in a straight line. `delay` covers latency.
function ShipMotion.Lead(origin, position, velocity, shellSpeed, delay)
	local point = position
	for _ = 1, 3 do
		point = position + velocity * ((point - origin).Magnitude / shellSpeed + delay)
	end
	return point
end

return ShipMotion
