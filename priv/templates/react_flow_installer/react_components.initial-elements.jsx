export const initialNodes = [
  {
    id: "annotation-1",
    type: "annotation",
    data: { label: "React Flow overview example" },
    position: { x: 20, y: 20 }
  },
  {
    id: "tools-1",
    type: "tools",
    data: { label: "Toolbar Node" },
    position: { x: 300, y: 80 }
  },
  {
    id: "resizer-1",
    type: "resizer",
    data: { label: "Resizable Node" },
    position: { x: 570, y: 60 }
  },
  {
    id: "circle-1",
    type: "circle",
    data: { label: "Circle" },
    position: { x: 340, y: 280 }
  },
  {
    id: "text-1",
    type: "textinput",
    data: { label: "Editable text" },
    position: { x: 620, y: 270 }
  }
]

export const initialEdges = [
  { id: "e1-2", source: "annotation-1", target: "tools-1", animated: true },
  { id: "e2-3", source: "tools-1", target: "resizer-1", type: "button" },
  { id: "e2-4", source: "tools-1", target: "circle-1" },
  { id: "e4-5", source: "circle-1", target: "text-1", type: "button" }
]
