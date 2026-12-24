"
I tell that documents were put into a document or taken out of it, or that somebody asked for the content of one of them. Whoever provides the content acts on `loaded`.
"
Class {
	#name : 'YSubdocumentsChanged',
	#superclass : 'YDocumentEvent',
	#instVars : [
		'added',
		'removed',
		'loaded'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'accessing' }
YSubdocumentsChanged >> added [

	^ added
]

{ #category : 'accessing' }
YSubdocumentsChanged >> added: addedDocuments removed: removedDocuments loaded: loadedDocuments [

	added := addedDocuments.
	removed := removedDocuments.
	loaded := loadedDocuments
]

{ #category : 'accessing' }
YSubdocumentsChanged >> loaded [
	"Answer the documents whose content somebody asked for."

	^ loaded
]

{ #category : 'accessing' }
YSubdocumentsChanged >> removed [

	^ removed
]
