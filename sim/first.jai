#run build();

build :: () {
	start_time:= seconds_since_init();

	options:= get_build_options();
	args:= options.compile_time_command_line;

	set_build_options_dc(.{do_output=false});

	set_optimization(*options, .VERY_DEBUG);
	options.output_path = "out/";
	options.output_executable_name = "dev";
	options.backend = .X64;

	should_execute:= false;
	debug_mode:= true;
	enable_tracy:= false;
	is_release:= false;
	is_dynamic:= false;
	is_reload:= false;
	for arg: args {
		if arg == {
			case "in_editor";
				should_execute = true;
			case "nodebug";
				debug_mode = false;
			case "dev";
				options.text_output_flags = 0;
				options.arithmetic_overflow_check = .FATAL;
			case "run";
				should_execute = true;
			case "t";
				options.text_output_flags |= .OUTPUT_TIMING_INFO;
			case "ll";
				options.text_output_flags |= .OUTPUT_LINK_LINE;
			case "forx";
				options.debug_for_expansions = true;
		}
	}
	make_directory_if_it_does_not_exist(options.output_path);

	w:= compiler_create_workspace(options.output_executable_name);

	set_build_options(options, w);

	compiler_begin_intercept(w);

	constants_sb: String_Builder;
	print_to_builder(*constants_sb, "DEBUG::%;", debug_mode);
	constants_string:= builder_to_string(*constants_sb);

	add_build_string(constants_string, w);
	add_build_file("main.jai", w);
	// add_build_file("local_environment.jai", w);

	n_to_complete:= 1;
	n_complete:= 0;
	there_were_errors:= false;
	while 1 {
		message:= compiler_wait_for_message();
		if message.kind == {
			case .COMPLETE; {
				complete:= cast(*Message_Complete) message;
				if complete.error_code != .NONE {
					there_were_errors = true;
				}
				n_complete += 1;
				if n_complete == n_to_complete break;
			}
		}
	}
	compiler_end_intercept(w);

	end_time:= seconds_since_init();
	if !(options.text_output_flags & .OUTPUT_TIMING_INFO)  log("Compiled in % s", end_time - start_time);

	if !there_were_errors {
		if should_execute  autorun_the_exe(w, false);
	}
}

autorun_the_exe :: (w: Workspace, use_debugger: bool) {
	using options := get_build_options(w);
	if output_type == .EXECUTABLE {
		run_string := ifx output_path then join(output_path, output_executable_name,, temp) else output_executable_name;
		log("Running: %\n", run_string);
		result := ifx use_debugger
			then Process.run_command("remedybg.exe", "-g", "-q", run_string)
			else Process.run_command(run_string);
		if result.exit_code != 0 {
			if result.type == {
				case .FAILED_TO_LAUNCH; log_error("Program failed to launch.");
				case .EXITED;  log_error(tprint("Program exited with code %.", result.exit_code));
				case .SIGNALED;  log_error(tprint("Program quit due to signal %.", result.signal));
				case;  log_error(tprint("Unexpected result from running the program: %", result));
			}
		}
	}
}


#import "Compiler";
#import "Basic";
#import "String";
#import "File";
#import "File_Utilities";
Process :: #import "Process";
#import "Windows";
