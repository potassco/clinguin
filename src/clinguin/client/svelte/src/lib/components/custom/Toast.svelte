<script lang="ts">
  import { toast } from "svelte-sonner";

  import type { ElementProps } from "$lib/frontendElement";
  let { element }: ElementProps = $props();

  const show = {
	success: toast.success,
	error: toast.error,
	warning: toast.warning,
	info: toast.info,
  } as const;

  $effect(() => {
	const type = element.attr("type", "info") as keyof typeof show;
	(show[type] ?? show.info)(element.attr("title"), {
		id: element.node.id,
		description: element.attr("description") || undefined,
	});
  });
</script>
