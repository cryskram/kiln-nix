import assert from "node:assert/strict";
import { test } from "node:test";
import { effortBand, pickTarget, readSignals } from "../jev-router.ts";

type Messages = Parameters<typeof readSignals>[0];
const user = (content: string) => ({ role: "user", content });
const result = (toolName: string, isError = false) => ({ role: "toolResult", toolName, isError, content: [] });
const signals = (...messages: unknown[]) => readSignals(messages as Messages, "continue");

test("a new message sees what happened in the turn before it", () => {
	const seen = signals(user("fix it"), result("edit"), result("bash", true), result("bash", true), user("continue"));
	assert.equal(seen.edits, true);
	assert.equal(seen.toolErrors, 2);
	assert.equal(pickTarget("chat", {}, seen), "muse-ember-1.1");
	assert.equal(effortBand("coding", "standard", {}, seen).floor, "xhigh");
});

test("older turns do not count", () => {
	const seen = signals(user("one"), result("bash", true), user("two"), result("read"), user("continue"));
	assert.equal(seen.toolErrors, 0);
	assert.equal(seen.edits, false);
});

test("a first message has no history", () => {
	assert.equal(signals(user("continue")).toolErrors, 0);
});
