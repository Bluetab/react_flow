import { Handle, NodeResizer, Position } from "@xyflow/react"

export default function ResizerNode({ data, selected }) {
  return (
    <div className="relative min-h-24 min-w-44 rounded-lg border border-emerald-300 bg-emerald-50 p-3">
      <NodeResizer isVisible={selected} lineClassName="border-emerald-500" />
      <div className="text-sm font-semibold text-emerald-900">{data?.label || "Resizable"}</div>
      <div className="mt-1 text-xs text-emerald-700">Drag handles to resize me</div>
      <Handle type="target" position={Position.Left} />
      <Handle type="source" position={Position.Bottom} />
    </div>
  )
}
