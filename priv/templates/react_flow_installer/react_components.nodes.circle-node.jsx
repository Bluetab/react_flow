import { Handle, Position } from "@xyflow/react"

export default function CircleNode({ data }) {
  return (
    <div className="flex h-24 w-24 items-center justify-center rounded-full border-2 border-sky-400 bg-sky-100 text-xs font-semibold text-sky-800 shadow-sm">
      {data?.label || "Circle"}
      <Handle type="target" position={Position.Left} />
      <Handle type="source" position={Position.Right} />
    </div>
  )
}
