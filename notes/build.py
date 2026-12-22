#!/bin/python3

import sys
import os
import subprocess
import shutil

def read_entire_file(path):
	s = ""
	with open(path) as f:
		s = f.read()
	return s

def write_entire_file(path, content):
	with open(path, 'w') as f:
		print(content, file=f)

def ensure_dir(directory):
	if not os.path.exists(directory):
		os.makedirs(directory)

args = sys.argv

prog_name = args[1]
action = None
if len(args) >= 3:
	action = args[2]

build_dir = "build/"+prog_name
ensure_dir(build_dir)

if action == "sf":
	s = read_entire_file("run.m.template")
	s = s.replace("%", prog_name)
	write_entire_file("run.m", s)
	os.system("sf run.m")

elif prog_name == "c":
	shutil.copyfile("../competition-benchmark-2024-program.hex", "../processor/programs/program.hex")
	shutil.copyfile("../competition-benchmark-2024-data.hex", "../processor/programs/data.hex")

elif prog_name == "softwareblink":
	shutil.copyfile("../softwareblink/program.hex", "../processor/programs/program.hex")
	shutil.copyfile("../softwareblink/data.hex", "../processor/programs/data.hex")

elif prog_name == "pnr":
	BUILD_DIR = "../build"
	CPU_DIR = "../processor"
	p = subprocess.run(["yosys", "-q", "-l", BUILD_DIR+"/yosys_output.txt", "./yscripts/sail.ys"], cwd=CPU_DIR)
	if p.returncode != 0:  exit(p.returncode)
	p = subprocess.run(["nextpnr-ice40", "--up5k", "--package", "uwg30", "--json", BUILD_DIR+"/sail.json", "--pcf", "./pcf/sail.pcf", "--asc", BUILD_DIR+"/sail.asc", "-q", "-l", BUILD_DIR+"/nextpnr_log.txt", * args[2:]], cwd=CPU_DIR)
	if p.returncode != 0:  exit(p.returncode)

elif prog_name == "p":
	p = subprocess.run(["icetime", "-p", "pcf/sail.pcf", "-P", "uwg30", "-d", "up5k", "-t", "-r", "../build/icetime_report.txt", "-j", "../build/icetime_report.json", "-o", "../build/icetime_netlist.v", "../build/sail.asc"], cwd="../processor")
	if p.returncode != 0:  exit(p.returncode)
	p = subprocess.run(["icepack", "../build/sail.asc", "../build/design.bin"], cwd="../processor")
	if p.returncode != 0:  exit(p.returncode)

elif action == None:
	init_name = "init"
	if prog_name == "test":
		init_name = "init_test"

	mf = read_entire_file("Makefile.template")
	write_entire_file(build_dir+"/Makefile", mf)
	env = {"INIT": init_name, "PROGRAM": prog_name, "PROGRAM-SF": prog_name+"-sf", "PATH": os.environ["PATH"]}
	p = subprocess.run("make", cwd=build_dir, env=env)
	if p.returncode != 0:  exit(p.returncode)
	p = subprocess.run(["make", "install"], cwd=build_dir, env=env)
	if p.returncode != 0:  exit(p.returncode)
