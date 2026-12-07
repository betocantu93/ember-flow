import DefaultNode from './default-node.gts';
import InputNode from './input-node.gts';
import OutputNode from './output-node.gts';
import GroupNode from './group-node.gts';
import type { NodeTypes } from '../types.ts';

export { DefaultNode, InputNode, OutputNode, GroupNode };

export const builtinNodeTypes: NodeTypes = {
  default: DefaultNode,
  input: InputNode,
  output: OutputNode,
  group: GroupNode,
};
