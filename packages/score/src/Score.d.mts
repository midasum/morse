export type rules = { target: number; decay: number; length: number };
export type t = { began: number; at: number; height: number; highest: number; owes: boolean };

export const easy: rules;
export const medium: rules;
export const hard: rules;
export const elite: rules;

export function start(now: number): t;
export function succeeds(score: t, rules: rules, now: number, worth?: number): t;
export function fails(score: t, rules: rules, now: number): t;
export function left(score: t, rules: rules, now: number): number;
export function over(score: t, rules: rules, now: number): boolean;
export function bar(score: t, rules: rules, now: number): number;
export function best(score: t, rules: rules): number;
export function points(bar: number): number;
