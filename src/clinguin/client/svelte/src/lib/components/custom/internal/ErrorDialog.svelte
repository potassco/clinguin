<script lang="ts">
  import { AlertDialog } from "bits-ui";
  import { buttonVariants } from "$lib/components/ui/button/index.js";

  export let title = "Error";
  export let code: number | null = null;
  export let message = "";
</script>

<AlertDialog.Root open={true}>
  <AlertDialog.Portal>
    <AlertDialog.Overlay
      class="bg-black/10 duration-100 supports-backdrop-filter:backdrop-blur-xs data-open:animate-in data-open:fade-in-0 data-closed:animate-out data-closed:fade-out-0 fixed inset-0 isolate z-50"
    />
    <AlertDialog.Content
      class="grid max-w-[calc(100%-2rem)] gap-6 rounded-xl bg-popover p-6 text-sm text-popover-foreground ring-1 ring-foreground/10 duration-100 sm:max-w-md data-open:animate-in data-open:fade-in-0 data-open:zoom-in-95 data-closed:animate-out data-closed:fade-out-0 data-closed:zoom-out-95 fixed top-1/2 left-1/2 z-50 w-full -translate-x-1/2 -translate-y-1/2 outline-none"
    >
      <div class="flex flex-col gap-2 text-center sm:text-left">
        <AlertDialog.Title class="text-lg font-semibold">
          {title}{#if code !== null} ({code}){/if}
        </AlertDialog.Title>
        <AlertDialog.Description class="whitespace-pre-line text-sm text-muted-foreground">
          {message}
        </AlertDialog.Description>
      </div>
      <div class="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
        <AlertDialog.Action
          class={buttonVariants()}
          onclick={() => window.location.reload()}
        >
          Reload
        </AlertDialog.Action>
      </div>
    </AlertDialog.Content>
  </AlertDialog.Portal>
</AlertDialog.Root>
