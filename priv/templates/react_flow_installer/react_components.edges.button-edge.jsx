import { BaseEdge, EdgeLabelRenderer, getBezierPath } from "@xyflow/react"

export default function ButtonEdge(props) {
  const [path, labelX, labelY] = getBezierPath(props)

  return (
    <>
      <BaseEdge id={props.id} path={path} />
      <EdgeLabelRenderer>
        <button
          className="absolute -translate-x-1/2 -translate-y-1/2 rounded border border-zinc-300 bg-white px-2 py-0.5 text-xs shadow-sm"
          style={{ left: `${labelX}px`, top: `${labelY}px` }}
          type="button"
        >
          edge
        </button>
      </EdgeLabelRenderer>
    </>
  )
}
