<script lang="ts">
  import { appContext } from "$lib/context.svelte";
  import Renderer from "$lib/Renderer.svelte";
  import { Toaster } from "$lib/components/ui/sonner";
  import Spinner from "$lib/components/custom/internal/Spinner.svelte";
  import ErrorDialog from "$lib/components/custom/internal/ErrorDialog.svelte";
  import Inspector from "$lib/components/custom/internal/Inspector.svelte";
</script>

<svelte:window
	ondragover={appContext.handleDrag}
	ondrop={appContext.handleDrag}
	ondragend={() => (appContext.drops = [])}
/>

<div class="flex min-h-screen">
  <main class="min-w-0 flex-1 overflow-x-auto">
    {#await appContext.connectionPromise}
      {#if appContext.connected}
        <div class="fixed right-4 bottom-4">
          <Spinner />
        </div>
      {:else}
        <div class="fixed inset-0 flex items-center justify-center">
          <Spinner />
        </div>
      {/if}
    {:catch err}
      <ErrorDialog
        title="Error"
        code={500}
        message={`Failed to connect to the server.\n\n${String(err.message ?? err)}`}
      />
    {/await}

    {#if appContext.error}
      <ErrorDialog
        title={appContext.error.title}
        code={appContext.error.code}
        message={appContext.error.message}
      />
    {:else if appContext.ui}
      <Renderer node={appContext.ui} />
    {/if}

    {#if appContext.loading}
      <div class="fixed right-4 bottom-4">
        <Spinner />
      </div>
    {/if}

    <Toaster />
  </main>

  {#if appContext.inspectorEnabled}
    <Inspector />
  {/if}
</div>
