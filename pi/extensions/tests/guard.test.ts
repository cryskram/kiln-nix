// Runs modules/pi/guard.nix through pi-guard's own matcher; `nix flake check` sets PI_GUARD and GUARD_RULES.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { join } from "node:path";
import { test } from "node:test";
import { pathToFileURL } from "node:url";

const guard = process.env.PI_GUARD!;
const load = (path: string) => import(pathToFileURL(path).href);
const { parse } = await load(createRequire(join(guard, "package.json")).resolve("unbash"));
const { extractAllCommandsFromAST } = await load(join(guard, "src/extract.ts"));
const { expandWrapperCommands } = await load(join(guard, "src/wrappers.ts"));
const { resolveBashAction } = await load(join(guard, "src/matching.ts"));
const { getCommandArgs, getCommandName } = await load(join(guard, "src/resolve.ts"));
const rules = JSON.parse(readFileSync(process.env.GUARD_RULES!, "utf8")).rules.bash;

function strictest(command: string): string {
	const { commands } = expandWrapperCommands(extractAllCommandsFromAST(parse(command), command));
	const actions = commands.map((c: unknown) => resolveBashAction(getCommandName(c), getCommandArgs(c), rules));
	return ["deny", "ask", "allow"].find((action) => actions.includes(action)) ?? "none";
}

const expected: Record<string, string[]> = {
	deny: [
		"dd if=a of=b",
		"sudo dd if=a of=b",
		"run0 dd if=a of=b",
		"psql -c 'drop table x'",
		"psql -c 'DROP TABLE x'",
		"mysql -e 'truncate table x'",
		"redis-cli flushall",
	],
	ask: [
		"rm -rf x",
		"rm -vrf x",
		"rm -f -r x",
		"run0 rm -rf x",
		"git clean -df",
		"git clean -xdf",
		"git push origin main --force",
		"terraform apply --auto-approve",
		"terragrunt run-all destroy",
		"run0 reboot",
	],
	allow: [
		"rm -f x",
		"git clean -n",
		"git push origin main",
		"psql -c 'select dropped_at from x'",
		"redis-cli get x",
		"terraform plan",
		"run0 systemctl restart docker",
	],
};

for (const [action, commands] of Object.entries(expected)) {
	for (const command of commands) test(`${action}: ${command}`, () => assert.equal(strictest(command), action));
}
