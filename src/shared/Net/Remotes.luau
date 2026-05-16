--!strict
-- Lazily creates/finds named RemoteEvent/RemoteFunction instances, shared by client and
-- server. Instances live under ReplicatedStorage.Remotes -- a sibling of
-- ReplicatedStorage.Shared, not inside it -- because that path has no entry in
-- default.project.json, so Rojo never reconciles or prunes it on resync.
--
-- ValidatedRemote.luau is the only server-side module that should call the getters below;
-- gameplay code reaches a remote only through the validation wrapper.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local function getRemotesFolder(): Folder
	if IS_SERVER then
		local existing = ReplicatedStorage:FindFirstChild("Remotes")
		if existing then
			return existing :: Folder
		end
		local folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
		return folder
	end

	return ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

local function getOrCreate(name: string, className: "RemoteEvent" | "RemoteFunction"): Instance
	local root = getRemotesFolder()

	if IS_SERVER then
		local existing = root:FindFirstChild(name)
		if existing then
			return existing
		end
		local instance = Instance.new(className)
		instance.Name = name
		instance.Parent = root
		return instance
	end

	return root:WaitForChild(name)
end

local Remotes = {}

function Remotes.GetRemoteEvent(name: string): RemoteEvent
	return getOrCreate(name, "RemoteEvent") :: RemoteEvent
end

function Remotes.GetRemoteFunction(name: string): RemoteFunction
	return getOrCreate(name, "RemoteFunction") :: RemoteFunction
end

return Remotes
