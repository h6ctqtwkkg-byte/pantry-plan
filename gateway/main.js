// Starts the gateway in the foreground, on loopback by default. See BUILD-003.md for setup. Stop it with Ctrl-C.
import { loadConfig } from './config.js';
import { createGateway } from './server.js';

const config = loadConfig();
const server = createGateway(config, { log: (m) => console.error(`[gateway] ${m}`) });
server.listen(config.port, config.host, () => {
  const { port } = server.address();
  console.log(`Pantry Plan gateway on http://${config.host}:${port}`);
  console.log(config.provider
    ? `AI provider: ${config.provider.kind}, model ${config.provider.model}`
    : `Meal drafts not connected: ${config.notConfiguredReason}`);
  console.log(config.foodProvider ? `Food matching model: ${config.foodProvider.model}` : 'Food matching needs ANTHROPIC_API_KEY.');
  if (config.kroger) console.log(`Kroger pilot callback: ${config.kroger.redirectURI}`);
});
for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => server.close(() => process.exit(0)));
