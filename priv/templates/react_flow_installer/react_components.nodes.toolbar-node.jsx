import { Handle, NodeToolbar, Position } from "@xyflow/react"

export default function ToolbarNode({ data }) {
  return (
    <div className="rounded-lg border border-zinc-300 bg-white p-3 shadow-sm">
      <NodeToolbar isVisible position="top">
        <div className="rounded-md border border-zinc-200 bg-zinc-900 px-2 py-1 text-xs text-white">
          Toolbar actions
        </div>
      </NodeToolbar>
      <div className="text-sm font-medium text-zinc-800">{data?.label || "Toolbar node"}</div>
      <Handle type="target" position={Position.Left} />
      <Handle type="source" position={Position.Right} />
    </div>
  )
}
