--!strict
local PoolManager = {}
local pools = {}

-- 1. Hàm đăng ký Pool
function PoolManager.RegisterPool(poolName: string, classModule: any, template: Instance, prewarmSize: number)
	pools[poolName] = {
		Class = classModule,
		Template = template,
		Available = {}
	}
	
	-- Prewarm: Sinh trước object vào bộ nhớ
	for _ = 1, prewarmSize do
		local newObj = classModule.new(template:Clone())
		table.insert(pools[poolName].Available, newObj)
	end
end

-- 2. Hàm lấy Object ra dùng
function PoolManager.Get(poolName: string, ...): any
	local pool = pools[poolName]
	assert(pool, "Chưa đăng ký pool: " .. poolName)
	
	local obj = table.remove(pool.Available)
	
	if not obj then
		obj = pool.Class.new(pool.Template:Clone())
	end
	
	if obj.Reset then
		obj:Reset(...)
	end
	
	return obj
end

-- 3. Hàm thu hồi Object
function PoolManager.Release(poolName: string, obj: any)
	local pool = pools[poolName]
	if pool then
		table.insert(pool.Available, obj)
		if obj.Model then
			obj.Model.Parent = nil -- Giấu khỏi workspace
		end
	else
		if obj.Model then
			obj.Model:Destroy()
		end
	end
end

return PoolManager
