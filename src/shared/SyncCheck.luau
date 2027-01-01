--!strict
-- Temporary setup check. Both sides load this module, so seeing both messages
-- in Studio's Output window proves the shared, server and client folders synced.

local SyncCheck = {}

function SyncCheck.message(side: string): string
	return `[SyncCheck] {side} code is synced`
end

return SyncCheck
