/**
 * Read the Host-generation model catalog from whichever service the running DSH provides.
 *
 * DSH 0.3 removed `SessionController.modelCatalog()`: the directory now lives on
 * `ctx.modelController.catalog()`. This plugin still supports both releases, so it asks for the
 * optional `modelController` service first and falls back to the old SessionController method.
 */
import type { Context } from '@deepseek-ai/cordis'
import type { ModelCatalog } from '@deepseek-ai/dsh-api-session-controller/types'

/** The two service faces the catalog has lived behind. */
interface CatalogController {
  catalog?: () => Promise<ModelCatalog>
  modelCatalog?: () => Promise<ModelCatalog>
}

/**
 * Read the model catalog for Host-generation selectors.
 * @param ctx - the plugin context that may carry either service.
 * @returns the provider-grouped catalog.
 * @throws when the Host provides neither method (an unsupported DSH build).
 */
export async function readModelCatalog(ctx: Context): Promise<ModelCatalog> {
  const controller = ctx.get('modelController') as CatalogController | undefined
  if (typeof controller?.catalog === 'function') return controller.catalog()
  const legacy = ctx.get('sessionController') as CatalogController | undefined
  if (typeof legacy?.modelCatalog === 'function') return legacy.modelCatalog()
  throw new Error('This Host provides neither modelController.catalog() nor sessionController.modelCatalog()')
}
