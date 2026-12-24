Extension { #name : 'YDocument' }

{ #category : '*Yjs-Tools' }
YDocument >> inspectionStructs: aBuilder [
	"What the document knows about its own history: who wrote what, in the order of each client, but not when."

	<inspectorPresentationOrder: 1 title: 'Changes by client'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: ((SpStringTableColumn title: 'Client' evaluated: [ :each | each client printString ])
				   beSortable;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Clock' evaluated: [ :each | each clock printString ]);
		  addColumn: (SpStringTableColumn title: 'Length' evaluated: [ :each | each length printString ]);
		  addColumn: (SpStringTableColumn title: 'Deleted' evaluated: [ :each |
					   each isDeleted
						   ifTrue: [ 'yes' ]
						   ifFalse: [ '' ] ]);
		  addColumn: (SpStringTableColumn title: 'Content' evaluated: [ :each | each printString truncateWithElipsisTo: 200 ]);
		  items: (self critical: [ Array streamContents: [ :stream | store structsDo: [ :each | stream nextPut: each ] ] ]);
		  yourself
]

{ #category : '*Yjs-Tools' }
YDocument >> inspectionTypes: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Shared types'>
	^ YInspectedNode treeOf: (YInspectedNode rootsOf: self) to: aBuilder
]
