<script lang="ts">
	import { cn } from "$lib/utils.js";
	import LoaderCircleIcon from "@lucide/svelte/icons/loader-circle";
	import type { SVGAttributes } from "svelte/elements";

	let {
		class: className,
		role = "status",
		"aria-label": ariaLabel = "Loading",
		...restProps
	}: SVGAttributes<SVGSVGElement> = $props();
</script>

<LoaderCircleIcon
	{role}
	aria-label={ariaLabel}
	stroke="currentColor"
	class={cn("size-4 animate-spin", className)}
	{...restProps}
/>
