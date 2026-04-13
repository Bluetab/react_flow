export const initialNodes = [
  {
    id: "1",
    type: "input",
    data: { label: "Input node" },
    position: { x: 80, y: 120 }
  },
  {
    id: "2",
    data: { label: "Transform" },
    position: { x: 350, y: 120 }
  },
  {
    id: "3",
    type: "output",
    data: { label: "Output node" },
    position: { x: 620, y: 120 }
  }
]

export const initialEdges = [
  { id: "e1-2", source: "1", target: "2", animated: true },
  { id: "e2-3", source: "2", target: "3" }
]
