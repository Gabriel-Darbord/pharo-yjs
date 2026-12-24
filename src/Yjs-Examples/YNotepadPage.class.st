"
I am the web page of the YNotepad: a text area on the same text, with the unmodified Yjs in the browser.

"
Class {
	#name : 'YNotepadPage',
	#superclass : 'Object',
	#category : 'Yjs-Examples-Notepad',
	#package : 'Yjs-Examples',
	#tag : 'Notepad'
}

{ #category : 'page' }
YNotepadPage >> html [

	^ '<!DOCTYPE html>
<html lang="en">
<meta charset="utf-8">
<title>Notepad</title>
<style>body { font: 16px sans-serif; margin: 2em } textarea { width: 100%; height: 60vh; font: inherit }</style>
<h1>Notepad</h1>
<textarea id="text" aria-label="Text" disabled></textarea>
<p id="people">Connecting</p>
<script type="module">
' , self script , '
</script>
</html>
'
]

{ #category : 'answering' }
YNotepadPage >> responseFor: aRequest [

	^ aRequest uri pathSegments isEmpty
		  ifTrue: [ ZnResponse ok: (ZnEntity with: self html type: (ZnMimeType textHtml charSet: 'utf-8')) ]
		  ifFalse: [ ZnResponse notFound: aRequest uri ]
]

{ #category : 'page' }
YNotepadPage >> script [
	"A text area only says that it changed, so the difference is looked for. No character of two units is cut in two."

	^ 'import * as Y from "https://esm.sh/yjs@13.6.33"
import { WebsocketProvider } from "https://esm.sh/y-websocket@3.1.0?deps=yjs@13.6.33,y-protocols@1.0.7"

const doc = new Y.Doc()
const text = doc.getText("text")
const area = document.getElementById("text")
const people = document.getElementById("people")
const provider = new WebsocketProvider(`${location.protocol === "https:" ? "wss" : "ws"}://${location.host}`, "notepad", doc)

let cursors = []
const isLow = unit => unit >= 0xDC00 && unit <= 0xDFFF

area.addEventListener("input", () => {
  const [before, after] = [text.toString(), area.value]
  let start = 0
  while (start < Math.min(before.length, after.length) && before[start] === after[start]) start++
  if (isLow(before.charCodeAt(start)) || isLow(after.charCodeAt(start))) start--
  let end = 0
  while (end < Math.min(before.length, after.length) - start && before.at(-1 - end) === after.at(-1 - end)) end++
  if (end > 0 && isLow(before.charCodeAt(before.length - end))) end--
  doc.transact(() => {
    text.delete(start, before.length - end - start)
    text.insert(start, after.slice(start, after.length - end))
  }, area)
})

doc.on("beforeTransaction", () => {
  cursors = [area.selectionStart, area.selectionEnd].map(index => Y.createRelativePositionFromTypeIndex(text, Math.min(index, text.length)))
})
text.observe((event, transaction) => {
  if (transaction.origin === area) return
  area.value = text.toString()
  area.setSelectionRange(...cursors.map(each => Y.createAbsolutePositionFromRelativePosition(each, doc).index))
})

provider.awareness.setLocalStateField("user", { name: "Browser" })
provider.awareness.on("change", () => {
  people.textContent = "Here: " + [...provider.awareness.getStates().values()].map(state => state.user?.name ?? "?").join(", ")
})
provider.on("sync", () => { area.disabled = false })
'
]
