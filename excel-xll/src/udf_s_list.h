/* The settings functions (written by hand; the call code of each is in rmx_settings.c).
   RMX_UDF(c_name, excel_name, n_args, kinds, n_out, arg_names, out_names): kind d = number, s = text. */
RMX_UDF(settings_default, "PRESSURE_SETTINGS_DEFAULT", 0, "", 1, "", "applied")
RMX_UDF(settings_set, "PRESSURE_SETTINGS_SET", 3, "sdd", 1, "key,value,std_dev", "applied")
RMX_UDF(settings_get, "PRESSURE_SETTINGS_GET", 1, "s", 2, "key", "value,std_dev")
RMX_UDF(settings_apply_yaml, "PRESSURE_SETTINGS_YAML_APPLY", 1, "s", 1, "text", "applied")
RMX_UDF(settings_apply_env_text, "PRESSURE_SETTINGS_ENV_APPLY", 1, "s", 1, "text", "applied")
RMX_UDF(settings_from_file, "PRESSURE_SETTINGS_FROM_FILE", 1, "s", 1, "path", "applied")
RMX_UDF(settings_from_env, "PRESSURE_SETTINGS_FROM_ENV", 0, "", 1, "", "applied")
RMX_UDF(settings_yaml, "PRESSURE_SETTINGS_YAML", 0, "", 1, "", "text")
RMX_UDF(settings_describe, "PRESSURE_SETTINGS_DESCRIBE", 0, "", 7, "", "key,value,std_dev,unit,citation,locator,text")
