Extension { #name : 'YXmlFragment' }

{ #category : '*Yjs-Tools' }
YXmlFragment >> inspectionXml: aBuilder [

	<inspectorPresentationOrder: -1 title: 'XML'>
	^ aBuilder newText
		  text: self string;
		  beNotEditable;
		  yourself
]
