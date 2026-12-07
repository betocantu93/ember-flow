import config from './click-connect.ts';

export default {
  ...config,
  flowProps: { ...config.flowProps, panOnDrag: false, selectionOnDrag: true },
} satisfies FlowConfig;
