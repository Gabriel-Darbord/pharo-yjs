Extension { #name : 'YText' }

{ #category : '*Yjs-Tools' }
YText >> inspectedYjsParts [
	"The characters are in my own line already."

	^ Array streamContents: [ :stream |
			  | index |
			  index := 0.
			  self do: [ :each |
					  index := index + 1.
					  each isCharacter ifFalse: [ stream nextPut: index -> each ] ] ]
]

{ #category : '*Yjs-Tools' }
YText >> inspectionFormatting: aBuilder [

	<inspectorPresentationOrder: -1 title: 'Formatting'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Content' evaluated: [ :each | each content displayString ]);
		  addColumn: (SpStringTableColumn title: 'Attributes' evaluated: [ :each | YJsonWriter stringFrom: each attributes ]);
		  items: self asDelta operations asOrderedCollection;
		  yourself
]

{ #category : '*Yjs-Tools' }
YText >> inspectionText: aBuilder [

	<inspectorPresentationOrder: -2 title: 'Text'>
	^ aBuilder newText
		  text: self string;
		  beNotEditable;
		  yourself
]
