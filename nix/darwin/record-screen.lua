-- Loaded by the Record Screen scene collection. When a recording starts, hands
-- its file to the helper, which saves each audio track beside it once the
-- recording ends, however it ends.
obs = obslua

function script_load(settings)
	obs.obs_frontend_add_event_callback(function(event)
		if event == obs.OBS_FRONTEND_EVENT_RECORDING_STARTED then
			local output = obs.obs_frontend_get_recording_output()
			local output_settings = obs.obs_output_get_settings(output)
			local path = obs.obs_data_get_string(output_settings, "path")
			obs.obs_data_release(output_settings)
			obs.obs_output_release(output)
			obs.script_log(obs.LOG_INFO, "Saving the audio tracks of " .. path .. " when the recording ends")
			os.execute("/etc/record-screen/helper save-audio '" .. path:gsub("'", "'\\''") .. "' >/dev/null 2>&1 &")
		end
	end)
end
